package modchart.backend.graphics;

import flixel.FlxBasic;
import flixel.FlxCamera;
import flixel.graphics.FlxGraphic;
import flixel.graphics.tile.FlxDrawTrianglesItem;
import flixel.math.FlxPoint;
import flixel.system.FlxAssets.FlxShader;
import flixel.util.FlxSignal;
import flixel.util.FlxSort;
import haxe.ds.IntMap;
import haxe.ds.Vector;
import modchart.backend.graphics.renderers.*;
import modchart.backend.standalone.FrameSnapshot;
import modchart.backend.standalone.LegacyAdapterBridge;
import modchart.engine.PlayField;
import openfl.display.BlendMode;

using modchart.backend.util.SortUtil;
using modchart.backend.util.VectorUtil;

typedef RendererStats = {
	var drawCommands:Int;
	var activeArrows:Int;
	var activeHolds:Int;
	var activePaths:Int;
	var vertexCount:Int;
	var emitTimeMs:Float;
	var holdSubdivisions:Int;
}

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class CtxRenderer {
	var ctx:Context;

	public var stats:RendererStats = {
		drawCommands: 0,
		activeArrows: 0,
		activeHolds: 0,
		activePaths: 0,
		vertexCount: 0,
		emitTimeMs: 0,
		holdSubdivisions: 4
	};

	public static inline final FM_BUILD_TAG:String = "unit-cm-co-v1";
	public static var adaptiveMaxSubdivisions:Int = 4;

	var __fpsSum:Float = 0;
	var __fpsFrames:Int = 0;
	var __lastStamp:Float = 0;
	static inline final FPS_WINDOW:Int = 12;

	public function new() {}

	inline function updateAdaptiveSubdivisions(now:Float):Void {
		if (!Config.ADAPTIVE_HOLD_SUBDIVISIONS) {
			adaptiveMaxSubdivisions = Config.MAX_HOLD_SUBDIVISIONS;
			return;
		}
		final delta = now - __lastStamp;
		__lastStamp = now;
		if (delta <= 0 || delta > 1)
			return;

		__fpsSum += 1.0 / delta;
		__fpsFrames++;
		if (__fpsFrames >= FPS_WINDOW) {
			final avgFps = __fpsSum / __fpsFrames;
			final targetFps:Float = flixel.FlxG.drawFramerate > 0 ? flixel.FlxG.drawFramerate : 60;
			final lowThreshold = Math.max(45.0, targetFps * 0.72);
			final severeThreshold = Math.max(30.0, targetFps * 0.55);
			final highThreshold = Math.max(56.0, targetFps * 0.90);

			if (avgFps < severeThreshold && adaptiveMaxSubdivisions > Config.MIN_HOLD_SUBDIVISIONS) {
				adaptiveMaxSubdivisions -= 2;
				if (adaptiveMaxSubdivisions < Config.MIN_HOLD_SUBDIVISIONS)
					adaptiveMaxSubdivisions = Config.MIN_HOLD_SUBDIVISIONS;
			} else if (avgFps < lowThreshold && adaptiveMaxSubdivisions > Config.MIN_HOLD_SUBDIVISIONS) {
				adaptiveMaxSubdivisions--;
			} else if (avgFps >= highThreshold && adaptiveMaxSubdivisions < Config.MAX_HOLD_SUBDIVISIONS) {
				adaptiveMaxSubdivisions++;
			}

			__fpsSum = 0;
			__fpsFrames = 0;
		}
	}

	var queue:Array<DrawCommand> = [];
	var count:Int = 0;
	var _tmpPoint:FlxPoint = FlxPoint.get();
	var _snapshot:FrameSnapshot = new FrameSnapshot();

	public function alloc(n:Int) {
		count = 0;
		if (queue.length < n) {
			var oldLen = queue.length;
			queue.resize(n);
			for (i in oldLen...n)
				queue[i] = null;
		}
	}

	public function emitArrowCmd(item:FlxSprite) {
		final dc = ctx.arrowRenderer.prepare(item);
		if (dc != null)
			dc.zIndex = Std.int(item._z);
		return dc;
	}

	public function emitHoldCmd(item:FlxSprite) {
		final dc = ctx.holdRenderer.prepare(item);
		if (dc != null)
			dc.zIndex = Std.int(item._z);
		return dc;
	}

	public function emitPathCmd(item:FlxSprite) {
		final dc = ctx.pathRenderer.prepare(item);
		if (dc != null)
			dc.zIndex = Std.int(item._z) + 1;
		return dc;
	}

	var emptyVec:openfl.Vector<Int> = new openfl.Vector<Int>(8, true, [for (i in 0...8) 0]);

	// Zero-allocation in-place Shell sort descending by zIndex (avoids O(n^2) spikes)
	inline function sortQueue() {
		var gap = count >> 1;
		while (gap > 0) {
			var i = gap;
			while (i < count) {
				final key = queue[i];
				final keyZ = key.zIndex;
				var j = i;
				while (j >= gap && queue[j - gap].zIndex < keyZ) {
					queue[j] = queue[j - gap];
					j -= gap;
				}
				queue[j] = key;
				i++;
			}
			gap >>= 1;
		}
	}

	inline function emitHoldsFast(snap:FrameSnapshot, player:Int, songPos:Float, applyTransform:Bool) {
		final holds = snap.holds[player];
		final hLen = holds.length;
		if (hLen == 0)
			return;
		final hLanes = snap.holdLane[player];
		final hTimes = snap.holdTime[player];
		final hParents = snap.holdParentTime[player];
		final hLens = snap.holdLen[player];
		final hEnds = snap.holdIsEnd[player];
		final hHits = snap.holdHit[player];
		final hSubs = snap.holdSubdivs[player];
		final holdRenderer = ctx.holdRenderer;
		for (h in 0...hLen) {
			final hold = holds[h];
			if (!getVisibility(hold))
				continue;
			final lane = hLanes[h];
			final cmd = holdRenderer.prepareFast(
				hold,
				player,
				lane,
				hHits[h],
				songPos,
				hTimes[h],
				snap.getRecX(lane, player),
				snap.getRecY(lane, player),
				hParents[h],
				hEnds[h],
				hLens[h],
				hSubs[h]
			);
			if (cmd != null) {
				cmd.zIndex = Std.int(hold._z);
				stats.activeHolds++;
				appendCmd(cmd, applyTransform);
			}
		}
	}

	// Legacy entry point (delegates to flat FrameSnapshot fast path)
	public function emit(items:Array<Array<Array<FlxSprite>>>, playfields:Array<PlayField>) {
		LegacyAdapterBridge.fillFromItems(Adapter.instance, items, _snapshot);
		emitFromSnapshot(_snapshot, playfields);
	}

	// New fast entry point (single fillFrame call, zero per-arrow virtual calls)
	public function emitSnapshot(playfields:Array<PlayField>) {
		Adapter.fastInstance.fillFrame(_snapshot);
		emitFromSnapshot(_snapshot, playfields);
	}

	function emitFromSnapshot(snap:FrameSnapshot, playfields:Array<PlayField>) {
		final tStart = haxe.Timer.stamp();
		updateAdaptiveSubdivisions(tStart);

		count = 0;
		hasDepthOrder = false;
		lastZIndex = 0;
		stats.drawCommands = 0;
		stats.activeArrows = 0;
		stats.activeHolds = 0;
		stats.activePaths = 0;
		stats.vertexCount = 0;
		stats.holdSubdivisions = adaptiveMaxSubdivisions;

		final renderPaths = Config.RENDER_ARROW_PATHS;
		final holdsBehind = Config.HOLDS_BEHIND_STRUM;
		final frameSongPos = snap.songPosition;
		final frameCurBeat = snap.curBeat;
		final frameCrochet = snap.crochet;
		final frameScrollSpeed = snap.scrollSpeed;
		final frameKeyCount = snap.keyCount;
		final frameDownScroll = snap.downscroll;
		final pLen = snap.receptors.length;

		for (f in 0...playfields.length) {
			var playfield = playfields[f];
			ctx = playfield.context;
			final arrowRenderer = ctx.arrowRenderer;
			final pathRenderer = ctx.pathRenderer;
			final applyTransform = @:privateAccess playfield.hasFieldTransform();
			playfield.modifiers.beginFrame(frameSongPos, frameCurBeat, frameCrochet, frameScrollSpeed, frameKeyCount, frameDownScroll);

			// Reset per-frame renderer caches & pools so modifier changes are never stale
			arrowRenderer.resetFrameCache();
			ctx.holdRenderer.resetFrameCache();
			pathRenderer.resetFrameCache();

			for (player in 0...pLen) {
				final receptors = snap.receptors[player];
				final rLanes = snap.receptorLane[player];
				final rTimes = snap.receptorTime[player];
				final rLen = receptors.length;

				final arrows = snap.arrows[player];
				final aLanes = snap.arrowLane[player];
				final aTimes = snap.arrowTime[player];
				final aLen = arrows.length;

				final attachments = snap.attachments[player];
				final sLanes = snap.attachLane[player];
				final sTimes = snap.attachTime[player];
				final sLen = attachments.length;

				if (rLen == 0 && aLen == 0 && snap.holds[player].length == 0 && sLen == 0)
					continue;

				// path stuff
				if (renderPaths && rLen > 0) {
					for (r in 0...rLen) {
						final rec = receptors[r];
						final lane = rLanes[r];
						final cmd = pathRenderer.prepareFast(rec, lane, player, frameSongPos, snap.getRecX(lane, player), snap.getRecY(lane, player));
						if (cmd != null) {
							cmd.zIndex = Std.int(rec._z) + 1;
							stats.activePaths++;
							appendCmd(cmd, applyTransform);
						}
					}
				}

				// holds (behind strums)
				if (holdsBehind)
					emitHoldsFast(snap, player, frameSongPos, applyTransform);

				// receptors
				for (r in 0...rLen) {
					final receptor = receptors[r];
					if (!getVisibility(receptor))
						continue;
					final lane = rLanes[r];
					final cmd = arrowRenderer.prepareFast(receptor, player, lane, false, rTimes[r], frameSongPos, snap.getRecX(lane, player), snap.getRecY(lane, player));
					if (cmd != null) {
						cmd.zIndex = Std.int(receptor._z);
						stats.activeArrows++;
						appendCmd(cmd, applyTransform);
					}
				}

				// holds (infront of strums)
				if (!holdsBehind)
					emitHoldsFast(snap, player, frameSongPos, applyTransform);

				// tap arrow
				for (a in 0...aLen) {
					final arrow = arrows[a];
					if (!getVisibility(arrow))
						continue;
					final lane = aLanes[a];
					final cmd = arrowRenderer.prepareFast(arrow, player, lane, true, aTimes[a], frameSongPos, snap.getRecX(lane, player), snap.getRecY(lane, player));
					if (cmd != null) {
						cmd.zIndex = Std.int(arrow._z);
						stats.activeArrows++;
						appendCmd(cmd, applyTransform);
					}
				}

				// attachments (splashes)
				for (s in 0...sLen) {
					final attachment = attachments[s];
					if (!getVisibility(attachment))
						continue;
					final lane = sLanes[s];
					final cmd = arrowRenderer.prepareFast(attachment, player, lane, false, sTimes[s], frameSongPos, snap.getRecX(lane, player), snap.getRecY(lane, player));
					if (cmd != null) {
						cmd.zIndex = Std.int(attachment._z);
						stats.activeArrows++;
						appendCmd(cmd, applyTransform);
					}
				}
			}
			playfield.modifiers.endFrame();
		}

		if (count == 0) {
			stats.emitTimeMs = (haxe.Timer.stamp() - tStart) * 1000.0;
			return;
		}

		if (count > 1 && hasDepthOrder)
			sortQueue();

		var totalVerts = 0;
		var i = 0;
		var lastCam:FlxCamera = null;
		var lastGraphic:FlxGraphic = null;
		var lastAA:Bool = false;
		var lastColored:Bool = false;
		var lastBlend:BlendMode = null;
		var lastHasOffsets:Bool = false;
		var lastShader:FlxShader = null;
		var activeBatch:FlxDrawTrianglesItem = null;
		var lastSFx:Float = -999999;
		var lastSFy:Float = -999999;
		var cameraBounds:flixel.math.FlxRect = null;

		while (i < count) {
			var item = queue[i];
			totalVerts += (item.vertices.length >> 1);
			final cameras = item.cameras;
			final sf = item.parent.scrollFactor;
			final camLen = cameras.length;
			for (c in 0...camLen) {
				final camera = cameras[c];
				final camChanged = camera != lastCam;
				if (camChanged || item.graphic != lastGraphic || item.antialiasing != lastAA || item.isColored != lastColored
					|| item.blend != lastBlend || item.hasColorOffsets != lastHasOffsets || item.shader != lastShader) {
					activeBatch = camera.startTrianglesBatch(item.graphic, item.antialiasing, item.isColored, item.blend, item.hasColorOffsets, item.shader);
					lastGraphic = item.graphic;
					lastAA = item.antialiasing;
					lastColored = item.isColored;
					lastBlend = item.blend;
					lastHasOffsets = item.hasColorOffsets;
					lastShader = item.shader;
				}
				if (camChanged) {
					lastCam = camera;
					@:privateAccess cameraBounds = camera._bounds.set(camera.viewMarginLeft, camera.viewMarginTop, camera.viewWidth, camera.viewHeight);
					lastSFx = sf.x;
					lastSFy = sf.y;
					_tmpPoint.set(camera.scroll.x * -sf.x, camera.scroll.y * -sf.y);
				} else if (sf.x != lastSFx || sf.y != lastSFy) {
					lastSFx = sf.x;
					lastSFy = sf.y;
					_tmpPoint.set(camera.scroll.x * -sf.x, camera.scroll.y * -sf.y);
				}

				if (item.color != null)
					activeBatch.addTriangles(item.vertices, item.indices, item.uvs, emptyVec, _tmpPoint, cameraBounds, item.color);
				else if (item.colors != null)
					activeBatch.addGradientTriangles(item.vertices, item.indices, item.uvs, _tmpPoint, cameraBounds, item.colors);
			}
			i++;
		}

		stats.drawCommands = count;
		stats.vertexCount = totalVerts;
		stats.emitTimeMs = (haxe.Timer.stamp() - tStart) * 1000.0;
	}

	var hasDepthOrder:Bool = false;
	var lastZIndex:Int = 0;

	inline function appendCmd(dc:DrawCommand, applyTransform:Bool) {
		if (count == 0)
			lastZIndex = dc.zIndex;
		else if (!hasDepthOrder && dc.zIndex != lastZIndex)
			hasDepthOrder = true;
		@:privateAccess
		final finalCmd = applyTransform ? ctx.parent.transformCmd(dc) : dc;
		if (count >= queue.length)
			queue.push(finalCmd);
		else
			queue[count] = finalCmd;
		count++;
	}

	public function append(dc:DrawCommand) {
		@:privateAccess
		appendCmd(dc, ctx.parent.hasFieldTransform());
	}

	inline private function getVisibility(obj:flixel.FlxObject) {
		@:bypassAccessor obj.visible = false;
		return obj._fmVisible;
	}

	public function dispose() {
		queue.resize(0);
		count = 0;
	}
}
