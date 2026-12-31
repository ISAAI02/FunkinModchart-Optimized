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

	public static var adaptiveMaxSubdivisions:Int = 4;

	var __fpsSum:Float = 0;
	var __fpsFrames:Int = 0;
	var __lastStamp:Float = 0;
	static inline final FPS_WINDOW:Int = 24;

	public function new() {}

	inline function updateAdaptiveSubdivisions():Void {
		if (!Config.ADAPTIVE_HOLD_SUBDIVISIONS) {
			adaptiveMaxSubdivisions = Config.MAX_HOLD_SUBDIVISIONS;
			return;
		}
		final now = haxe.Timer.stamp();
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
			final highThreshold = Math.max(56.0, targetFps * 0.90);

			if (avgFps < lowThreshold && adaptiveMaxSubdivisions > Config.MIN_HOLD_SUBDIVISIONS)
				adaptiveMaxSubdivisions--;
			else if (avgFps >= highThreshold && adaptiveMaxSubdivisions < Config.MAX_HOLD_SUBDIVISIONS)
				adaptiveMaxSubdivisions++;

			__fpsSum = 0;
			__fpsFrames = 0;
		}
	}

	var queue:Array<DrawCommand> = [];
	var count:Int = 0;
	var _tmpPoint:FlxPoint = FlxPoint.get();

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
			dc.zIndex = Std.int(item._z * 1000);
		return dc;
	}

	public function emitHoldCmd(item:FlxSprite) {
		final dc = ctx.holdRenderer.prepare(item);
		if (dc != null)
			dc.zIndex = Std.int(item._z * 1000);
		return dc;
	}

	public function emitPathCmd(item:FlxSprite) {
		final dc = ctx.pathRenderer.prepare(item);
		if (dc != null)
			dc.zIndex = Std.int(item._z * 1000) + 1;
		return dc;
	}

	var emptyVec:openfl.Vector<Int> = new openfl.Vector<Int>(8, true, [for (i in 0...8) 0]);

	// Zero-allocation in-place insertion sort for [0, count) (fast on nearly Z-ordered frames)
	inline function sortQueue() {
		var i = 1;
		while (i < count) {
			final key = queue[i];
			final keyZ = key.zIndex;
			var j = i - 1;
			while (j >= 0 && queue[j].zIndex < keyZ) {
				queue[j + 1] = queue[j];
				j--;
			}
			queue[j + 1] = key;
			i++;
		}
	}

	inline function emitHolds(holds:Array<FlxSprite>) {
		if (holds != null) {
			for (h in 0...holds.length) {
				final hold = holds[h];
				if (!getVisibility(hold))
					continue;
				final cmd = emitHoldCmd(hold);
				if (cmd != null) {
					stats.activeHolds++;
					append(cmd);
				}
			}
		}
	}

	public function emit(items:Array<Array<Array<FlxSprite>>>, playfields:Array<PlayField>) {
		final tStart = haxe.Timer.stamp();
		updateAdaptiveSubdivisions();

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
		final frameSongPos = Adapter.instance.getSongPosition();
		final frameCurBeat = Adapter.instance.getCurrentBeat();

		for (f in 0...playfields.length) {
			var playfield = playfields[f];
			ctx = playfield.context;
			playfield.modifiers.beginFrame(frameSongPos, frameCurBeat);

			// Reset per-frame renderer caches & pools so modifier changes are never stale
			ctx.arrowRenderer.resetFrameCache();
			ctx.holdRenderer.resetFrameCache();
			ctx.pathRenderer.resetFrameCache();

			for (player in 0...items.length) {
				var curItems:Array<Array<FlxSprite>> = items[player];

				if (curItems == null || curItems.length == 0)
					continue;

				final receptors = curItems[0];
				final arrows = curItems[1];
				final holds = curItems[2];
				final attachments = curItems[3];

				// path stuff
				if (renderPaths && receptors != null) {
					for (r in 0...receptors.length) {
						final cmd = emitPathCmd(receptors[r]);
						if (cmd != null) {
							stats.activePaths++;
							append(cmd);
						}
					}
				}

				// holds (behind strums)
				if (holdsBehind)
					emitHolds(holds);

				// receptors
				if (receptors != null) {
					for (r in 0...receptors.length) {
						final receptor = receptors[r];
						if (!getVisibility(receptor))
							continue;
						final cmd = emitArrowCmd(receptor);
						if (cmd != null) {
							stats.activeArrows++;
							append(cmd);
						}
					}
				}

				// holds (infront of strums)
				if (!holdsBehind)
					emitHolds(holds);

				// tap arrow
				if (arrows != null) {
					for (a in 0...arrows.length) {
						final arrow = arrows[a];
						if (!getVisibility(arrow))
							continue;
						final cmd = emitArrowCmd(arrow);
						if (cmd != null) {
							stats.activeArrows++;
							append(cmd);
						}
					}
				}

				// attachments (splashes)
				if (attachments != null) {
					for (s in 0...attachments.length) {
						final attachment = attachments[s];
						if (!getVisibility(attachment))
							continue;
						final cmd = emitArrowCmd(attachment);
						if (cmd != null) {
							stats.activeArrows++;
							append(cmd);
						}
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

	public function append(dc:DrawCommand) {
		if (count == 0)
			lastZIndex = dc.zIndex;
		else if (!hasDepthOrder && dc.zIndex != lastZIndex)
			hasDepthOrder = true;
		@:privateAccess
		if (count >= queue.length)
			queue.push(ctx.parent.transformCmd(dc));
		else
			queue[count] = ctx.parent.transformCmd(dc);
		count++;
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
