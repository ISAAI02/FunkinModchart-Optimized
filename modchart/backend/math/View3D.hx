package modchart.backend.math;

import flixel.FlxG;

/**
 * Represents a perspective projection for modcharts.
 *
 * This class provides a basic perspective transformation based on OpenGL principles.
 * It allows transforming 3D world coordinates into 2D screen space, taking into account
 * field of view (FOV), aspect ratio, and depth scaling.
 *
 * Based on OpenGL tutorial:
 * @see https://ogldev.org/www/tutorial12/tutorial12.html
 */
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
final class View3D {
	/**
	 * Distance to the near clipping plane.
	 * Objects closer than this distance will not be rendered.
	 */
	public var near(default, set):Float = 0;

	/**
	 * Distance to the far clipping plane.
	 * Objects farther than this distance will not be rendered.
	 */
	public var far(default, set):Float = 1;

	/**
	 * Field of View (FOV) in radians.
	 * Defines the extent of the observable world projected onto the screen.
	 * 
	 * **NOTE:** This value defaults to 90 degrees (PI / 2).
	 */
	public var fov(default, set):Float;

	/**
	 * Distance range between the near and far clipping planes.
	 * Calculated as `near - far`.
	 */
	public var range(get, never):Float;

	/**
	 * Internal projection components.
	 */
	private var __tanHalfFov:Float = 0;

	private var __depthRange:Float = 1;
	private var __depthScale:Float = 1;
	private var __depthOffset:Float = 0;

	/**
	 * Camera position (eye).
	 * Ignored unless `useCamera` is enabled.
	 */
	public var position:Vector3 = new Vector3(0, 0, 0);

	/**
	 * Camera target (look-at point).
	 * Ignored unless `useCamera` is enabled.
	 */
	public var target:Vector3 = new Vector3(0, 0, -1);

	/**
	 * Camera up vector.
	 * Ignored unless `useCamera` is enabled.
	 */
	public var up:Vector3 = new Vector3(0, 1, 0);

	/**
	 * Enables camera-space transformation before projection.
	 * 
	 * Defaults to `Config.CAMERA3D_ENABLED`
	 */
	public var useCamera:Bool = Config.CAMERA3D_ENABLED;

	private var __forward:Vector3 = new Vector3();
	private var __right:Vector3 = new Vector3();
	private var __up:Vector3 = new Vector3();
	private var __dirtyCamera:Bool = true;
	private var __defaultOrigin:Vector3 = new Vector3();
	private var __tmpWorld:Vector3 = new Vector3();
	private var __originOverride:Bool = false;
	private var __overrideOriginX:Float = 0;
	private var __overrideOriginY:Float = 0;

	public function new() {
		fov = Math.PI / 2;
		updateProperties();
	}

	/**
	 * Overrides the projection center (e.g. from the target camera's dimensions).
	 */
	public inline function setOrigin(x:Float, y:Float):Void {
		__originOverride = true;
		__overrideOriginX = x;
		__overrideOriginY = y;
	}

	public inline function clearOrigin():Void {
		__originOverride = false;
	}

	private function set_near(value:Float):Float {
		if (near == value) return value;
		near = value;
		updateProperties();
		return value;
	}

	private function set_far(value:Float):Float {
		if (far == value) return value;
		far = value;
		updateProperties();
		return value;
	}

	private function set_fov(value:Float):Float {
		if (fov == value) return value;
		fov = value;
		updateProperties();
		return value;
	}

	private function get_range():Float {
		return near - far;
	}

	/**
	 * Updates internal projection properties based on current FOV and depth range.
	 */
	public function updateProperties():Void {
		__tanHalfFov = Math.tan(fov * 0.5);
		__depthRange = 1 / range;
		__depthScale = (near + far) * __depthRange;
		__depthOffset = 2 * near * (far * __depthRange);
	}

	/**
	 * Sets camera parameters using a look-at model.
	 * Enables camera transformation automatically.
	 */
	public inline function lookAt(eye:Vector3, center:Vector3, up:Vector3):Void {
		position.copyFrom(eye);
		target.copyFrom(center);
		this.up.copyFrom(up);
		__dirtyCamera = true;
		useCamera = true;
	}

	private inline function updateCameraBasis():Void {
		final fx = position.x - target.x;
		final fy = position.y - target.y;
		final fz = position.z - target.z;
		final fLen = Math.sqrt(fx * fx + fy * fy + fz * fz);
		final invF = fLen > 0 ? (1.0 / fLen) : 0.0;
		__forward.setTo(fx * invF, fy * invF, fz * invF);

		final rx = up.y * __forward.z - up.z * __forward.y;
		final ry = up.z * __forward.x - up.x * __forward.z;
		final rz = up.x * __forward.y - up.y * __forward.x;
		final rLen = Math.sqrt(rx * rx + ry * ry + rz * rz);
		final invR = rLen > 0 ? (1.0 / rLen) : 0.0;
		__right.setTo(rx * invR, ry * invR, rz * invR);

		__up.setTo(
			__forward.y * __right.z - __forward.z * __right.y,
			__forward.z * __right.x - __forward.x * __right.z,
			__forward.x * __right.y - __forward.y * __right.x
		);

		__dirtyCamera = false;
	}

	private inline function applyViewTransformInto(v:Vector3, out:Vector3):Vector3 {
		if (__dirtyCamera)
			updateCameraBasis();

		final px = v.x - position.x;
		final py = v.y - position.y;
		final pz = v.z - position.z;
		out.setTo(
			px * __right.x + py * __right.y + pz * __right.z,
			px * __up.x + py * __up.y + pz * __up.z,
			px * __forward.x + py * __forward.y + pz * __forward.z
		);
		return out;
	}

	/**
	 * Zero-allocation perspective projection into `out`.
	 */
	public inline function transformVectorInto(vector:Vector3, out:Vector3, ?origin:Null<Vector3>):Vector3 {
		final ox = origin != null ? origin.x : (__originOverride ? __overrideOriginX : FlxG.width * 0.5);
		final oy = origin != null ? origin.y : (__originOverride ? __overrideOriginY : FlxG.height * 0.5);
		final oz = origin != null ? origin.z : 0.0;

		var wx = vector.x;
		var wy = vector.y;
		var wz = vector.z;
		if (useCamera) {
			applyViewTransformInto(vector, __tmpWorld);
			wx = __tmpWorld.x;
			wy = __tmpWorld.y;
			wz = __tmpWorld.z;
		}

		final tx = wx - ox;
		final ty = wy - oy;
		final tz = wz - oz;

		final zClamped = tz - 1 < 0 ? tz - 1 : 0;
		final projectedZ = __depthScale * zClamped + __depthOffset;
		final safeZ = projectedZ != 0 ? projectedZ : 0.0001;
		final projectedFov = __tanHalfFov / safeZ;

		out.setTo(tx * projectedFov + ox, ty * projectedFov + oy, projectedZ);
		return out;
	}

	/**
	 * Transforms a 3D vector into 2D screen space using perspective projection.
	 *
	 * @param vector The 3D vector to project.
	 * @param origin Optional origin point for transformation (defaults to screen center).
	 * @return The projected 2D vector.
	 */
	public inline function transformVector(vector:Vector3, ?origin:Null<Vector3>):Vector3 {
		final out = new Vector3();
		return transformVectorInto(vector, out, origin);
	}
}
