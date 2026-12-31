package modchart.backend.graphics.renderers;

import flixel.FlxG;
import flixel.graphics.FlxGraphic;
import flixel.util.FlxDestroyUtil;
import openfl.geom.ColorTransform;

using flixel.util.FlxColorTransformUtil;

var pathVector = new Vector3();
var pathSamplePos = new Vector3();
var pathParam:ArrowData = {
	hitTime: 0,
	distance: 0,
	lane: 0,
	player: 0,
	isTapArrow: true
};

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
final class PathRenderer extends BaseRenderer<FlxSprite> {
	var __lineGraphic:FlxGraphic;
	var __lastDivisions:Int = -1;

	var uvt:openfl.Vector<Float>;
	var indices:openfl.Vector<Int>;
	var _pool:Array<DrawCommand> = [];
	var _poolIndex:Int = 0;

	public function updateTris(divisions:Int) {
		if (divisions != __lastDivisions) {
			uvt = new openfl.Vector<Float>(divisions * 12, true);
			indices = new openfl.Vector<Int>(divisions * 6, true);
			var ui = 0, ii = 0, vertCount = 0;
			for (div in 0...divisions) {
				for (_ in 0...4) {
					uvt[ui++] = 0;
					uvt[ui++] = 0;
					uvt[ui++] = 1;
				}

				indices[ii++] = vertCount;
				indices[ii++] = vertCount + 1;
				indices[ii++] = vertCount + 2;
				indices[ii++] = vertCount + 1;
				indices[ii++] = vertCount + 3;
				indices[ii++] = vertCount + 2;

				vertCount += 4;
			}
			__lastDivisions = divisions;
		}
	}

	inline function acquireCmd(segs:Int):DrawCommand {
		var dc:DrawCommand;
		if (_poolIndex < _pool.length) {
			dc = _pool[_poolIndex++];
			if (dc.vertices.length != segs * 8) {
				dc.vertices = new openfl.Vector<Float>(segs * 8, true);
				final cols = new NativeVector<ColorTransform>(segs);
				for (i in 0...segs)
					cols[i] = new ColorTransform();
				dc.colors = cols;
			}
			return dc;
		}
		final cols = new NativeVector<ColorTransform>(segs);
		for (i in 0...segs)
			cols[i] = new ColorTransform();
		dc = {
			parent: null,
			graphic: null,
			antialiasing: false,
			blend: NORMAL,
			cameras: null,
			shader: null,
			vertices: new openfl.Vector<Float>(segs * 8, true),
			uvs: null,
			indices: null,
			color: null,
			colors: cols,
			isColored: false,
			hasColorOffsets: false
		};
		_pool.push(dc);
		_poolIndex++;
		return dc;
	}

	public function new(parent:PlayField) {
		super(parent);

		__lineGraphic = FlxG.bitmap.create(1, 1, 0xFFFFFFFF, true);
		__lineGraphic.destroyOnNoUse = false;
		__lineGraphic.persist = true;
	}

	var __lastPlayer:Int = -1;
	var __lastAlpha:Float = 0;
	var __lastThickness:Float = 0;

	override public function resetFrameCache():Void {
		__lastPlayer = -1;
		_poolIndex = 0;
	}

	// the entry sprite should be A RECEPTOR / STRUM !!
	override public function prepare(item:FlxSprite):Null<DrawCommand> {
		final lane = Adapter.instance.getLaneFromArrow(item);
		final fn = Adapter.instance.getPlayerFromArrow(item);

		final canUseLast = fn == __lastPlayer;

		final pathAlpha = canUseLast ? __lastAlpha : parent.getPercent('arrowPathAlpha', fn);
		final pathThickness = canUseLast ? __lastThickness : parent.getPercent('arrowPathThickness', fn);

		__lastAlpha = pathAlpha;
		__lastThickness = pathThickness;
		__lastPlayer = fn;

		if (pathAlpha <= 0 || pathThickness <= 0)
			return null;

		final divisions = Std.int(15 * Config.ARROW_PATHS_CONFIG.RESOLUTION);
		if (divisions < 2)
			return null;

		final limit = 1800 + Config.ARROW_PATHS_CONFIG.LENGTH;
		final interval = limit / divisions;
		final songPos = Adapter.instance.getSongPosition();

		final segs = divisions - 1;
		updateTris(divisions);

		final dc = acquireCmd(segs);
		final vertices = dc.vertices;
		final transforms = dc.colors;

		var vi = 0;
		var tID:Int = 0;

		pathVector.setTo(
			Adapter.instance.getDefaultReceptorX(lane, fn) + Manager.ARROW_SIZEDIV2,
			Adapter.instance.getDefaultReceptorY(lane, fn) + Manager.ARROW_SIZEDIV2,
			0
		);

		final colored = Config.ARROW_PATHS_CONFIG.APPLY_COLOR;
		final applyAlpha = Config.ARROW_PATHS_CONFIG.APPLY_ALPHA;
		final applyScale = Config.ARROW_PATHS_CONFIG.APPLY_SCALE;
		final applyDepth = Config.ARROW_PATHS_CONFIG.APPLY_DEPTH;

		var hasC = false;
		var hasCOff = false;

		var hasLast = false;
		var lastX = 0.0, lastY = 0.0, lastZ = 1.0;
		var lastGlow = 0.0, lastGlowR = 1.0, lastGlowG = 1.0, lastGlowB = 1.0, lastAlpha = 1.0;

		for (index in 0...divisions) {
			final hitTime = -500 + interval * index;

			pathSamplePos.copyFrom(pathVector);
			pathParam.hitTime = songPos + hitTime;
			pathParam.distance = hitTime;
			pathParam.lane = lane;
			pathParam.player = fn;
			pathParam.isTapArrow = true;

			final output = parent.modifiers.getPath(pathSamplePos, pathParam);
			final curX = output.pos.x;
			final curY = output.pos.y;
			final curZ = output.pos.z != 0 ? output.pos.z : 1;
			final curScaleX = output.visuals.scaleX;

			if (hasLast) {
				final dx = curX - lastX;
				final dy = curY - lastY;
				final len = Math.sqrt(dx * dx + dy * dy);
				final nx = len > 0 ? (-dy / len) : 0;
				final ny = len > 0 ? (dx / len) : 0;

				final scaleFactor = applyScale ? curScaleX : 1;
				final t0 = (pathThickness * scaleFactor * (applyDepth ? (1 / lastZ) : 1)) * 0.5;
				final t1 = (pathThickness * scaleFactor * (applyDepth ? (1 / curZ) : 1)) * 0.5;

				vertices[vi++] = lastX + nx * t0;
				vertices[vi++] = lastY + ny * t0;
				vertices[vi++] = lastX - nx * t0;
				vertices[vi++] = lastY - ny * t0;
				vertices[vi++] = curX + nx * t1;
				vertices[vi++] = curY + ny * t1;
				vertices[vi++] = curX - nx * t1;
				vertices[vi++] = curY - ny * t1;

				final glow = colored ? lastGlow : 0;
				final fAlpha = applyAlpha ? lastAlpha : 1;
				final negGlow = 1 - glow;
				final absGlow = glow * 255;

				final ctr = transforms[tID++];
				ctr.redMultiplier = negGlow;
				ctr.greenMultiplier = negGlow;
				ctr.blueMultiplier = negGlow;
				ctr.alphaMultiplier = fAlpha * pathAlpha;
				ctr.redOffset = Math.round(lastGlowR * absGlow);
				ctr.greenOffset = Math.round(lastGlowG * absGlow);
				ctr.blueOffset = Math.round(lastGlowB * absGlow);
				ctr.alphaOffset = 0;

				if (ctr.hasRGBMultipliers() || ctr.alphaMultiplier != 1)
					hasC = true;
				if (ctr.hasRGBAOffsets())
					hasCOff = true;
			}

			hasLast = true;
			lastX = curX;
			lastY = curY;
			lastZ = curZ;
			lastGlow = output.visuals.glow;
			lastGlowR = output.visuals.glowR;
			lastGlowG = output.visuals.glowG;
			lastGlowB = output.visuals.glowB;
			lastAlpha = output.visuals.alpha;
		}

		dc.parent = item;
		dc.graphic = __lineGraphic;
		dc.antialiasing = false;
		dc.blend = NORMAL;
		dc.cameras = ModchartUtil.resolveCameras(parent, item);
		dc.shader = null;
		dc.uvs = uvt;
		dc.indices = indices;
		dc.color = null;
		dc.isColored = hasC;
		dc.hasColorOffsets = hasCOff;
		return dc;
	}

	override function dispose() {
		__lineGraphic.destroy();
		__lineGraphic = null;
		_pool.resize(0);
	}
}
