package modchart.backend.util;

import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.graphics.tile.FlxDrawTrianglesItem.DrawData;
import flixel.math.FlxAngle;
import flixel.math.FlxMath;
import flixel.math.FlxRect;
import haxe.ds.Vector;
import modchart.engine.events.Event;
import modchart.engine.events.types.AddEvent;
import modchart.engine.events.types.EaseEvent;
import openfl.geom.Matrix3D;

using StringTools;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:keep class ModchartUtil {
	// pain (we need this if we want support for sprite sheet packer)
	@:pure
	inline public static function getFrameAngle(spr:FlxSprite):Float {
		// return switch (spr.frame.angle) {
		// 	case ANGLE_90: 90;
		// 	case ANGLE_270 | ANGLE_NEG_90: 270;
		// 	default: 0; // ANGLE_0d
		// }
		return cast spr.frame.angle; // We can just do this, prevents an unused case warning too!
	}

	@:pure
	inline public static function resolveCameras(playfield:modchart.engine.PlayField, item:FlxSprite):Array<FlxCamera> {
		@:privateAccess
		var playfieldCameras = #if (flixel >= "5.7.0") playfield.getCameras() #else playfield._cameras #end;

		@:privateAccess
		var cameras = #if (flixel >= "5.7.0") item.getCameras() #else item._cameras #end;

		// fallback to def arrow cameras
		if (cameras == null || cameras.length == 0) {
			if (playfieldCameras == null || playfieldCameras.length == 0)
				cameras = Adapter.instance.getArrowCamera();
			else
				cameras = playfieldCameras;
		}

		return cameras;
	}

	inline public static function findEntryFrom(event:Event) {
		final possibleLastEvent = event.parent.getLastEventBefore(event);

		var entryPerc = 0.;

		if (possibleLastEvent != null) {
			final evType = possibleLastEvent.getType();
			if (evType == EASE) {
				var castedEvent:EaseEvent = cast possibleLastEvent;
				entryPerc = (castedEvent.ease(1) * castedEvent.target);
			} else if (evType == ADD) {
				var castedEvent:AddEvent = cast possibleLastEvent;
				@:privateAccess
				entryPerc = (castedEvent.entryPerc + (castedEvent.ease(1) * castedEvent.addAmount));
			} else {
				entryPerc = possibleLastEvent.target;
			}
		} else {
			entryPerc = event.modID >= 0 ? event.getModPercentByID(event.modID, event.player) : event.getModPercent(event.name, event.player);
		}

		return entryPerc;
	}

	@:noCompletion public static final _qX = new Quaternion(0, 0, 0, 1);
	@:noCompletion public static final _qY = new Quaternion(0, 0, 0, 1);
	@:noCompletion public static final _qZ = new Quaternion(0, 0, 0, 1);

	@:noDebug
	inline public static function buildRotationQuaternion(angleX:Float, angleY:Float, angleZ:Float, out:Quaternion):Bool {
		if (angleX == 0 && angleY == 0 && angleZ == 0) {
			return false;
		}

		final HALF_RAD = FlxAngle.TO_RAD * 0.5;
		// Fast-paths for single-axis rotations (skips 4 trig calls + 2 quaternion multiplies)
		if (angleX == 0 && angleY == 0) {
			final hz = angleZ * HALF_RAD;
			out.setTo(0, 0, sin(hz), cos(hz));
			return true;
		}
		if (angleY == 0 && angleZ == 0) {
			final hx = angleX * HALF_RAD;
			out.setTo(sin(hx), 0, 0, cos(hx));
			return true;
		}
		if (angleX == 0 && angleZ == 0) {
			final hy = angleY * HALF_RAD;
			out.setTo(0, sin(hy), 0, cos(hy));
			return true;
		}

		if (angleX != 0) {
			final hx = angleX * HALF_RAD;
			_qX.setTo(sin(hx), 0, 0, cos(hx));
		} else {
			_qX.setTo(0, 0, 0, 1);
		}
		if (angleY != 0) {
			final hy = angleY * HALF_RAD;
			_qY.setTo(0, sin(hy), 0, cos(hy));
		} else {
			_qY.setTo(0, 0, 0, 1);
		}
		if (angleZ != 0) {
			final hz = angleZ * HALF_RAD;
			_qZ.setTo(0, 0, sin(hz), cos(hz));
		} else {
			_qZ.setTo(0, 0, 0, 1);
		}

		switch (Config.ROTATION_ORDER) {
			case Z_X_Y:
				_qY.multiplyInPlace(_qX);
				_qY.multiplyInPlace(_qZ);
				out.setTo(_qY.x, _qY.y, _qY.z, _qY.w);
			case X_Y_Z:
				_qZ.multiplyInPlace(_qY);
				_qZ.multiplyInPlace(_qX);
				out.setTo(_qZ.x, _qZ.y, _qZ.z, _qZ.w);
			case X_Z_Y:
				_qY.multiplyInPlace(_qZ);
				_qY.multiplyInPlace(_qX);
				out.setTo(_qY.x, _qY.y, _qY.z, _qY.w);
			case Y_X_Z:
				_qZ.multiplyInPlace(_qX);
				_qZ.multiplyInPlace(_qY);
				out.setTo(_qZ.x, _qZ.y, _qZ.z, _qZ.w);
			case Y_Z_X:
				_qX.multiplyInPlace(_qZ);
				_qX.multiplyInPlace(_qY);
				out.setTo(_qX.x, _qX.y, _qX.z, _qX.w);
			case Z_Y_X:
				_qX.multiplyInPlace(_qY);
				_qX.multiplyInPlace(_qZ);
				out.setTo(_qX.x, _qX.y, _qX.z, _qX.w);
			case X_Y_X:
				_qX.multiplyInPlace(_qY);
				_qX.multiplyInPlace(_qX);
				out.setTo(_qX.x, _qX.y, _qX.z, _qX.w);
			case X_Z_X:
				_qX.multiplyInPlace(_qZ);
				_qX.multiplyInPlace(_qX);
				out.setTo(_qX.x, _qX.y, _qX.z, _qX.w);
			case Y_X_Y:
				_qY.multiplyInPlace(_qX);
				_qY.multiplyInPlace(_qY);
				out.setTo(_qY.x, _qY.y, _qY.z, _qY.w);
			case Y_Z_Y:
				_qY.multiplyInPlace(_qZ);
				_qY.multiplyInPlace(_qY);
				out.setTo(_qY.x, _qY.y, _qY.z, _qY.w);
			case Z_X_Z:
				_qZ.multiplyInPlace(_qX);
				_qZ.multiplyInPlace(_qZ);
				out.setTo(_qZ.x, _qZ.y, _qZ.z, _qZ.w);
			case Z_Y_Z:
				_qZ.multiplyInPlace(_qY);
				_qZ.multiplyInPlace(_qZ);
				out.setTo(_qZ.x, _qZ.y, _qZ.z, _qZ.w);
		}
		return true;
	}

	@:noCompletion public static final _qTmp = new Quaternion(0, 0, 0, 1);

	@:pure @:noDebug
	inline public static function rotate3DVectorInto(vec:Vector3, angleX:Float, angleY:Float, angleZ:Float, out:Vector3):Vector3 {
		if (!buildRotationQuaternion(angleX, angleY, angleZ, _qTmp)) {
			if (out != vec)
				out.copyFrom(vec);
			return out;
		}
		return _qTmp.rotateVectorInto(vec, out);
	}

	@:pure @:noDebug
	inline public static function rotate3DVector(vec:Vector3, angleX:Float, angleY:Float, angleZ:Float):Vector3 {
		return rotate3DVectorInto(vec, angleX, angleY, angleZ, vec);
	}

	inline static public function writeHoldUVT(arrow:FlxSprite, subs:Int, uv:openfl.Vector<Float>):openfl.Vector<Float> {
		var frameAngle = -ModchartUtil.getFrameAngle(arrow);
		var frameUV = arrow.frame.uv;

		var left = #if (flixel >= "6.1.0") frameUV.left #else frameUV.x #end;
		var right = #if (flixel >= "6.1.0") frameUV.right #else frameUV.y #end;
		var top = #if (flixel >= "6.1.0") frameUV.top #else frameUV.width #end;
		var bottom = #if (flixel >= "6.1.0") frameUV.bottom #else frameUV.height #end;

		var frameWidth = top - left;
		var frameHeight = bottom - right;
		var subDivided = 1.0 / subs;

		if ((frameAngle % 360) == 0) {
			for (curSub in 0...subs) {
				var uvOffset = subDivided * curSub;
				var v0 = right + uvOffset * frameHeight;
				var v1 = right + (uvOffset + subDivided) * frameHeight;
				var subIndex = curSub * 12;

				uv[subIndex] = left;
				uv[subIndex + 1] = v0;
				uv[subIndex + 2] = 1;

				uv[subIndex + 3] = top;
				uv[subIndex + 4] = v0;
				uv[subIndex + 5] = 1;

				uv[subIndex + 6] = left;
				uv[subIndex + 7] = v1;
				uv[subIndex + 8] = 1;

				uv[subIndex + 9] = top;
				uv[subIndex + 10] = v1;
				uv[subIndex + 11] = 1;
			}
			return uv;
		}

		var angleRad = frameAngle * (Math.PI / 180);
		var cosA = ModchartUtil.cos(angleRad);
		var sinA = ModchartUtil.sin(angleRad);
		var uCenter = left + frameWidth * .5;
		var vCenter = right + frameHeight * .5;

		for (curSub in 0...subs) {
			var uvOffset = subDivided * curSub;
			var v0 = right + uvOffset * frameHeight;
			var v1 = right + (uvOffset + subDivided) * frameHeight;
			var subIndex = curSub * 12;

			// tl
			var u = left - uCenter;
			var v = v0 - vCenter;
			uv[subIndex] = (u * cosA - v * sinA) + uCenter;
			uv[subIndex + 1] = (u * sinA + v * cosA) + vCenter;
			uv[subIndex + 2] = 1;

			// tr
			u = top - uCenter;
			v = v0 - vCenter;
			uv[subIndex + 3] = (u * cosA - v * sinA) + uCenter;
			uv[subIndex + 4] = (u * sinA + v * cosA) + vCenter;
			uv[subIndex + 5] = 1;

			// bl
			u = left - uCenter;
			v = v1 - vCenter;
			uv[subIndex + 6] = (u * cosA - v * sinA) + uCenter;
			uv[subIndex + 7] = (u * sinA + v * cosA) + vCenter;
			uv[subIndex + 8] = 1;

			// br
			u = top - uCenter;
			v = v1 - vCenter;
			uv[subIndex + 9] = (u * cosA - v * sinA) + uCenter;
			uv[subIndex + 10] = (u * sinA + v * cosA) + vCenter;
			uv[subIndex + 11] = 1;
		}

		return uv;
	}

	inline static public function getHoldUVT(arrow:FlxSprite, subs:Int):Vector<Float> {
		var tmp = new openfl.Vector<Float>(12 * subs, true);
		writeHoldUVT(arrow, subs, tmp);
		var uv = new Vector<Float>(12 * subs);
		for (i in 0...tmp.length)
			uv[i] = tmp[i];
		return uv;
	}

	/**
		map should be. [
			top left x,  top left y,
			top right x, top right y,
			bot left x,  bot left y
			bot right x, bot right y
		]
	 */
	inline static public function appendUVRotation(map:Array<Float>, angle:Float) {
		return map;
	}

	// gonna keep this shits inline cus are basic functions

	public static inline function getHalfPos():Vector3 {
		return new Vector3(Manager.ARROW_SIZEDIV2, Manager.ARROW_SIZEDIV2, 0, 0);
	}

	@:pure
	public static inline function sign(x:Int)
		return x == 0 ? 0 : x > 0 ? 1 : -1;

	@:pure
	public static inline function clamp(n:Float, l:Float, h:Float) {
		if (n < l)
			return l;
		if (n > h)
			return h;
		return n;
	}

	@:pure
	public static inline function sin(num:Float)
		return FlxMath.fastSin(num);

	@:pure
	public static inline function cos(num:Float)
		return FlxMath.fastCos(num);

	@:pure
	public static inline function tan(num:Float)
		return sin(num) / cos(num);

	@:pure
	@:deprecated("Use Vector3.interpolate instead.")
	inline public static function lerpVector3D(start:Vector3, end:Vector3, ratio:Float) {
		if (ratio == 0)
			return start;
		if (ratio == 1)
			return end;

		final diff = end.subtract(start);
		diff.scaleBy(ratio);

		return start.add(diff);
	}

	public static function coolTextFile(path:String):Array<String> {
		var trim:String;
		return [
			for (line in openfl.utils.Assets.getText(path).split("\n"))
				if ((trim = line.trim()) != "" && !trim.startsWith("#")) trim
		];
	}
}
