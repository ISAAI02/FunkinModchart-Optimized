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

class CtxRenderer {
	var ctx:Context;

	public function new() {}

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
				if (cmd != null)
					append(cmd);
			}
		}
	}

	public function emit(items:Array<Array<Array<FlxSprite>>>, playfields:Array<PlayField>) {
		count = 0;

		final renderPaths = Config.RENDER_ARROW_PATHS;
		final holdsBehind = Config.HOLDS_BEHIND_STRUM;

		for (f in 0...playfields.length) {
			var playfield = playfields[f];
			ctx = playfield.context;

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
						if (cmd != null)
							append(cmd);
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
						if (cmd != null)
							append(cmd);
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
						if (cmd != null)
							append(cmd);
					}
				}

				// attachments (splashes)
				if (attachments != null) {
					for (s in 0...attachments.length) {
						final attachment = attachments[s];
						if (!getVisibility(attachment))
							continue;
						final cmd = emitArrowCmd(attachment);
						if (cmd != null)
							append(cmd);
					}
				}
			}
		}

		if (count == 0)
			return;

		if (count > 1)
			sortQueue();

		var i = 0;
		while (i < count) {
			var item = queue[i];
			final cameras = item.cameras;
			final sf = item.parent.scrollFactor;
			for (c in 0...cameras.length) {
				final camera = cameras[c];
				var dc = camera.startTrianglesBatch(item.graphic, item.antialiasing, item.isColored, item.blend, item.hasColorOffsets, item.shader);
				@:privateAccess final cameraBounds = camera._bounds.set(camera.viewMarginLeft, camera.viewMarginTop, camera.viewWidth, camera.viewHeight);

				_tmpPoint.set(camera.scroll.x * -sf.x, camera.scroll.y * -sf.y);

				if (item.color != null)
					dc.addTriangles(item.vertices, item.indices, item.uvs, emptyVec, _tmpPoint, cameraBounds, item.color);
				else if (item.colors != null)
					dc.addGradientTriangles(item.vertices, item.indices, item.uvs, _tmpPoint, cameraBounds, item.colors);
			}
			i++;
		}
	}

	public function append(dc:DrawCommand) {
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
