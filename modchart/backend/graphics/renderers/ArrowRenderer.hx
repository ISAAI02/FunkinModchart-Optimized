package modchart.backend.graphics.renderers;

using flixel.util.FlxColorTransformUtil;

final matrix:Matrix = new Matrix();
final fMatrix:FlxMatrix = new FlxMatrix();
final rotationVector = new Vector3();
final helperVector = new Vector3();
final orientVector = new Vector3();
final viewVector = new Vector3();
final projVector = new Vector3();
final arrowDataScratch:ArrowData = {
	hitTime: 0,
	distance: 0,
	lane: 0,
	player: 0,
	isTapArrow: false
};
final QUAD_INDICES:openfl.Vector<Int> = new openfl.Vector<Int>(6, true, [0, 1, 2, 1, 3, 2]);

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
final class ArrowRenderer extends BaseRenderer<FlxSprite> {
	var __lastOrient:Float = 0;
	var __lastC2:Float = 0;
	var __lastPlayer:Int = -1;

	var _pool:Array<DrawCommand> = [];
	var _poolIndex:Int = 0;
	var _projZ0:Float = 1;
	var _projZ1:Float = 1;
	var _projZ2:Float = 1;
	var _projZ3:Float = 1;

	override public function resetFrameCache():Void {
		__lastPlayer = -1;
		_poolIndex = 0;
	}

	inline function acquireCmd():DrawCommand {
		if (_poolIndex < _pool.length) {
			return _pool[_poolIndex++];
		}
		final dc:DrawCommand = {
			parent: null,
			graphic: null,
			antialiasing: false,
			blend: null,
			shader: null,
			cameras: null,
			vertices: new openfl.Vector<Float>(8, true),
			uvs: new openfl.Vector<Float>(12, true),
			indices: QUAD_INDICES,
			color: new ColorTransform(),
			isColored: false,
			hasColorOffsets: false
		};
		_pool.push(dc);
		_poolIndex++;
		return dc;
	}

	override public function prepare(arrow:FlxSprite):Null<DrawCommand> {
		if (arrow.alpha <= 0 || arrow.frame == null || arrow.frame.frame == null)
			return null;

		final player = Adapter.instance.getPlayerFromArrow(arrow);
		final lane = Adapter.instance.getLaneFromArrow(arrow);
		final isTap = Adapter.instance.isTapNote(arrow);

		// setup the position
		var arrowTime = Adapter.instance.getTimeFromArrow(arrow);
		var songPos = Adapter.instance.getSongPosition();
		var arrowDiff = arrowTime - songPos;

		final canUseLast = player == __lastPlayer;

		final centered2 = canUseLast ? __lastC2 : (__lastC2 = parent.getPercent('centered2', player));
		final orient = canUseLast ? __lastOrient : (__lastOrient = parent.getPercent('orient', player));
		__lastPlayer = player;

		// apply centered 2 (aka centered path)
		if (isTap) {
			arrowDiff += FlxG.height * 0.25 * centered2;
		} else {
			arrowTime = songPos + (FlxG.height * 0.25 * centered2);
			arrowDiff = arrowTime - songPos;
		}

		arrowDataScratch.hitTime = arrowTime;
		arrowDataScratch.distance = arrowDiff;
		arrowDataScratch.lane = lane;
		arrowDataScratch.player = player;
		arrowDataScratch.isTapArrow = isTap;

		final baseRecX = Adapter.instance.getDefaultReceptorX(lane, player) + Manager.ARROW_SIZEDIV2;
		final baseRecY = Adapter.instance.getDefaultReceptorY(lane, player) + Manager.ARROW_SIZEDIV2;

		helperVector.setTo(baseRecX, baseRecY, 0);

		final output = parent.modifiers.getPath(helperVector, arrowDataScratch);
		final posX = output.pos.x;
		final posY = output.pos.y;
		final posZ = output.pos.z;

		final visuals = output.visuals;
		final visScaleX = visuals.scaleX;
		final visScaleY = visuals.scaleY;
		final visAlpha = visuals.alpha;
		final visGlow = visuals.glow;
		final visGlowR = visuals.glowR;
		final visGlowG = visuals.glowG;
		final visGlowB = visuals.glowB;
		final visAngleX = visuals.angleX;
		final visAngleY = visuals.angleY;
		var visAngleZ = visuals.angleZ;
		final visSkewX = visuals.skewX;
		final visSkewY = visuals.skewY;

		// internal mods
		if (orient != 0) {
			orientVector.setTo(baseRecX, baseRecY, 0);
			final nextOutput = parent.modifiers.getPath(orientVector, arrowDataScratch, 1, false, true);
			final nextPos = nextOutput.pos;
			visAngleZ += FlxAngle.wrapAngle((-90 + (Math.atan2(nextPos.y - posY, nextPos.x - posX) * FlxAngle.TO_DEG)) * orient);
		}

		final finalAlpha = arrow.alpha * visAlpha;
		if (finalAlpha <= 0)
			return null;

		final depth = posZ;
		final depthScale = depth != 0 ? (1 / depth) : 1;
		final planeWidth = arrow.frame.frame.width * arrow.scale.x * .5;
		final planeHeight = arrow.frame.frame.height * arrow.scale.y * .5;

		arrow._z = (depth - 1) * 1000;

		final dc = acquireCmd();
		final vertices = dc.vertices;
		final uvData = dc.uvs;

		final x1 = arrow.flipX ? planeWidth : -planeWidth;
		final x2 = arrow.flipX ? -planeWidth : planeWidth;
		final y1 = arrow.flipY ? planeHeight : -planeHeight;
		final y2 = arrow.flipY ? -planeHeight : planeHeight;

		final hasSkew = (visSkewX != 0 || visSkewY != 0);
		if (hasSkew) {
			matrix.identity();
			matrix.b = ModchartUtil.tan(visSkewY * FlxAngle.TO_RAD);
			matrix.c = ModchartUtil.tan(visSkewX * FlxAngle.TO_RAD);
		}

		final totalAngleZ = ModchartUtil.getFrameAngle(arrow) + visAngleZ + arrow.angle;
		final zScaleFactor = 0.001 * Config.Z_SCALE;

		// Project 4 corners with zero heap allocations
		@:privateAccess {
			for (corner in 0...4) {
				final cx = (corner == 0 || corner == 2) ? x1 : x2;
				final cy = (corner < 2) ? y1 : y2;

				rotationVector.setTo(cx, cy, 0);
				ModchartUtil.rotate3DVectorInto(rotationVector, visAngleX, visAngleY, totalAngleZ, rotationVector);

				var rx = rotationVector.x;
				var ry = rotationVector.y;
				if (hasSkew) {
					final tx = matrix.__transformX(rx, ry);
					final ty = matrix.__transformY(rx, ry);
					rx = tx;
					ry = ty;
				}
				rx = rx * depthScale * visScaleX;
				ry = ry * depthScale * visScaleY;

				viewVector.setTo(rx + posX, ry + posY, rotationVector.z * zScaleFactor);
				this.view.transformVectorInto(viewVector, projVector);

				final vi = corner * 2;
				vertices[vi] = projVector.x;
				vertices[vi + 1] = projVector.y;

				final safeZ = projVector.z > 0.0001 ? projVector.z : 0.0001;
				if (corner == 0) _projZ0 = safeZ;
				else if (corner == 1) _projZ1 = safeZ;
				else if (corner == 2) _projZ2 = safeZ;
				else _projZ3 = safeZ;
			}
		}

		final uvRectangle = arrow.frame.uv;
		var k = 0;

		#if (flixel == "6.1.0")
		uvData[k++] = uvRectangle.left;
		uvData[k++] = uvRectangle.right;
		uvData[k++] = 1 / _projZ0;
		uvData[k++] = uvRectangle.top;
		uvData[k++] = uvRectangle.right;
		uvData[k++] = 1 / _projZ1;
		uvData[k++] = uvRectangle.top;
		uvData[k++] = uvRectangle.bottom;
		uvData[k++] = 1 / _projZ2;
		uvData[k++] = uvRectangle.left;
		uvData[k++] = uvRectangle.bottom;
		uvData[k++] = 1 / _projZ3;
		#elseif (flixel >= "6.1.1")
		uvData[k++] = uvRectangle.left;
		uvData[k++] = uvRectangle.top;
		uvData[k++] = 1 / _projZ0;
		uvData[k++] = uvRectangle.right;
		uvData[k++] = uvRectangle.top;
		uvData[k++] = 1 / _projZ1;
		uvData[k++] = uvRectangle.left;
		uvData[k++] = uvRectangle.bottom;
		uvData[k++] = 1 / _projZ2;
		uvData[k++] = uvRectangle.right;
		uvData[k++] = uvRectangle.bottom;
		uvData[k++] = 1 / _projZ3;
		#else
		uvData[k++] = uvRectangle.x;
		uvData[k++] = uvRectangle.y;
		uvData[k++] = 1 / _projZ0;
		uvData[k++] = uvRectangle.width;
		uvData[k++] = uvRectangle.y;
		uvData[k++] = 1 / _projZ1;
		uvData[k++] = uvRectangle.x;
		uvData[k++] = uvRectangle.height;
		uvData[k++] = 1 / _projZ2;
		uvData[k++] = uvRectangle.width;
		uvData[k++] = uvRectangle.height;
		uvData[k++] = 1 / _projZ3;
		#end

		final absGlow = visGlow * 255;
		final negGlow = 1 - visGlow;

		final color = dc.color;
		final srcColor = arrow.colorTransform;
		color.redMultiplier = negGlow * (srcColor != null ? srcColor.redMultiplier : 1);
		color.greenMultiplier = negGlow * (srcColor != null ? srcColor.greenMultiplier : 1);
		color.blueMultiplier = negGlow * (srcColor != null ? srcColor.blueMultiplier : 1);
		color.alphaMultiplier = finalAlpha;
		color.redOffset = Math.round(visGlowR * absGlow) + (srcColor != null ? srcColor.redOffset : 0);
		color.greenOffset = Math.round(visGlowG * absGlow) + (srcColor != null ? srcColor.greenOffset : 0);
		color.blueOffset = Math.round(visGlowB * absGlow) + (srcColor != null ? srcColor.blueOffset : 0);
		color.alphaOffset = srcColor != null ? srcColor.alphaOffset : 0;

		dc.parent = arrow;
		dc.graphic = arrow.graphic;
		dc.antialiasing = arrow.antialiasing;
		dc.blend = arrow.blend;
		dc.cameras = ModchartUtil.resolveCameras(parent, arrow);
		dc.shader = arrow.shader;
		dc.colors = null;
		dc.isColored = color.hasRGBMultipliers() || color.alphaMultiplier != 1;
		dc.hasColorOffsets = color.hasRGBAOffsets();

		return dc;
	}
}
