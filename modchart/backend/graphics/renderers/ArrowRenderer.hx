package modchart.backend.graphics.renderers;

using flixel.util.FlxColorTransformUtil;

final matrix:Matrix = new Matrix();
final fMatrix:FlxMatrix = new FlxMatrix();
final orientVector = new Vector3();
final viewVector = new Vector3();
final projVector = new Vector3();
final _arrowRotQ = new Quaternion(0, 0, 0, 1);
final arrowDataScratch:ArrowData = {
	hitTime: 0,
	distance: 0,
	lane: 0,
	player: 0,
	isTapArrow: false
};
final helperVector = new Vector3();
final QUAD_INDICES:openfl.Vector<Int> = new openfl.Vector<Int>(6, true, [0, 1, 2, 1, 3, 2]);

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
final class ArrowRenderer extends BaseRenderer<FlxSprite> {
	var _centered2ID:Int;
	var _orientID:Int;
	var __lastOrient:Float = 0;
	var __lastC2:Float = 0;
	var __lastPlayer:Int = -1;

	public function new(parent:PlayField) {
		super(parent);
		@:privateAccess {
			_centered2ID = parent.modifiers.__findID('centered2');
			_orientID = parent.modifiers.__findID('orient');
		}
	}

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
		return prepareFast(
			arrow,
			player,
			lane,
			Adapter.instance.isTapNote(arrow),
			Adapter.instance.getTimeFromArrow(arrow),
			Adapter.instance.getSongPosition(),
			Adapter.instance.getDefaultReceptorX(lane, player),
			Adapter.instance.getDefaultReceptorY(lane, player)
		);
	}

	public function prepareFast(arrow:FlxSprite, player:Int, lane:Int, isTap:Bool, arrowTime:Float, songPos:Float, recX:Float, recY:Float):Null<DrawCommand> {
		if (arrow.alpha <= 0 || arrow.frame == null || arrow.frame.frame == null)
			return null;

		// setup the position
		var arrowDiff = arrowTime - songPos;

		final canUseLast = player == __lastPlayer;

		final centered2 = canUseLast ? __lastC2 : (__lastC2 = @:privateAccess parent.modifiers.__getUnsafe(_centered2ID, player));
		final orient = canUseLast ? __lastOrient : (__lastOrient = @:privateAccess parent.modifiers.__getUnsafe(_orientID, player));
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

		final baseRecX = recX + Manager.ARROW_SIZEDIV2;
		final baseRecY = recY + Manager.ARROW_SIZEDIV2;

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

		final finalAlpha = arrow.alpha * visAlpha;
		if (finalAlpha <= 0)
			return null;

		// internal mods (only evaluate orient for visible arrows)
		if (orient != 0) {
			orientVector.setTo(baseRecX, baseRecY, 0);
			final nextOutput = parent.modifiers.getPath(orientVector, arrowDataScratch, 1, false, true);
			final nextPos = nextOutput.pos;
			visAngleZ += FlxAngle.wrapAngle((-90 + (Math.atan2(nextPos.y - posY, nextPos.x - posX) * FlxAngle.TO_DEG)) * orient);
		}

		final depth = posZ > 0.0001 ? posZ : 0.0001;
		final depthScale = 1.0 / depth;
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
			matrix.b = visSkewY != 0 ? ModchartUtil.tan(visSkewY * FlxAngle.TO_RAD) : 0;
			matrix.c = visSkewX != 0 ? ModchartUtil.tan(visSkewX * FlxAngle.TO_RAD) : 0;
		}

		final totalAngleZ = ModchartUtil.getFrameAngle(arrow) + visAngleZ + arrow.angle;
		final zScaleFactor = 0.001 * Config.Z_SCALE;

		// Precompute 3D rotation basis ONCE per arrow instead of 4x inside the corner loop
		final hasRot = ModchartUtil.buildRotationQuaternion(visAngleX, visAngleY, totalAngleZ, _arrowRotQ);
		var m00 = 1.0, m10 = 0.0, m20 = 0.0;
		var m01 = 0.0, m11 = 1.0, m21 = 0.0;
		if (hasRot) {
			final qx = _arrowRotQ.x, qy = _arrowRotQ.y, qz = _arrowRotQ.z, qw = _arrowRotQ.w;
			final xx = qx * qx, yy = qy * qy, zz = qz * qz;
			final xy = qx * qy, xz = qx * qz, yz = qy * qz;
			final wx = qw * qx, wy = qw * qy, wz = qw * qz;
			m00 = 1.0 - 2.0 * (yy + zz);
			m10 = 2.0 * (xy + wz);
			m20 = 2.0 * (xz - wy);
			m01 = 2.0 * (xy - wz);
			m11 = 1.0 - 2.0 * (xx + zz);
			m21 = 2.0 * (yz + wx);
		}

		// Project 4 corners with zero heap allocations
		@:privateAccess {
			final useCam = this.view.useCamera;
			final flatNoCam = !hasRot && !useCam;
			var flatFov = 1.0;
			var flatSafeZ = 1.0;
			var flatOx = 0.0;
			var flatOy = 0.0;
			if (flatNoCam) {
				flatOx = this.view.__originOverride ? this.view.__overrideOriginX : FlxG.width * 0.5;
				flatOy = this.view.__originOverride ? this.view.__overrideOriginY : FlxG.height * 0.5;
				final projZ = this.view.__depthScale * -1.0 + this.view.__depthOffset;
				flatSafeZ = projZ != 0 ? projZ : 0.0001;
				flatFov = this.view.__tanHalfFov / flatSafeZ;
				if (flatSafeZ <= 0.0001)
					flatSafeZ = 0.0001;
			}

			for (corner in 0...4) {
				final cx = (corner == 0 || corner == 2) ? x1 : x2;
				final cy = (corner < 2) ? y1 : y2;

				var rx = hasRot ? (m00 * cx + m01 * cy) : cx;
				var ry = hasRot ? (m10 * cx + m11 * cy) : cy;
				final rz = hasRot ? (m20 * cx + m21 * cy) : 0.0;

				if (hasSkew) {
					final tx = matrix.__transformX(rx, ry);
					final ty = matrix.__transformY(rx, ry);
					rx = tx;
					ry = ty;
				}
				rx = rx * depthScale * visScaleX;
				ry = ry * depthScale * visScaleY;

				final vi = corner * 2;
				var safeZ:Float;
				if (flatNoCam) {
					vertices[vi] = (rx + posX - flatOx) * flatFov + flatOx;
					vertices[vi + 1] = (ry + posY - flatOy) * flatFov + flatOy;
					safeZ = flatSafeZ;
				} else {
					viewVector.setTo(rx + posX, ry + posY, rz * zScaleFactor);
					this.view.transformVectorInto(viewVector, projVector);
					vertices[vi] = projVector.x;
					vertices[vi + 1] = projVector.y;
					safeZ = projVector.z > 0.0001 ? projVector.z : 0.0001;
				}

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
		final hasGlow = visGlow != 0;
		if (srcColor != null) {
			color.redMultiplier = negGlow * srcColor.redMultiplier;
			color.greenMultiplier = negGlow * srcColor.greenMultiplier;
			color.blueMultiplier = negGlow * srcColor.blueMultiplier;
			color.alphaMultiplier = finalAlpha;
			if (hasGlow) {
				color.redOffset = Math.round(visGlowR * absGlow) + srcColor.redOffset;
				color.greenOffset = Math.round(visGlowG * absGlow) + srcColor.greenOffset;
				color.blueOffset = Math.round(visGlowB * absGlow) + srcColor.blueOffset;
			} else {
				color.redOffset = srcColor.redOffset;
				color.greenOffset = srcColor.greenOffset;
				color.blueOffset = srcColor.blueOffset;
			}
			color.alphaOffset = srcColor.alphaOffset;
		} else {
			color.redMultiplier = negGlow;
			color.greenMultiplier = negGlow;
			color.blueMultiplier = negGlow;
			color.alphaMultiplier = finalAlpha;
			if (hasGlow) {
				color.redOffset = Math.round(visGlowR * absGlow);
				color.greenOffset = Math.round(visGlowG * absGlow);
				color.blueOffset = Math.round(visGlowB * absGlow);
			} else {
				color.redOffset = 0;
				color.greenOffset = 0;
				color.blueOffset = 0;
			}
			color.alphaOffset = 0;
		}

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
