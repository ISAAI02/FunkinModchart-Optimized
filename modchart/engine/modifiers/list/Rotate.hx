package modchart.engine.modifiers.list;

import flixel.FlxG;
import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;
import modchart.backend.util.ModchartUtil;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Rotate extends Modifier {
	var _rotXID:Int;
	var _rotYID:Int;
	var _rotZID:Int;
	var _originVec:Vector3 = new Vector3();
	var _prepQ:Quaternion = new Quaternion(0, 0, 0, 1);
	var _prepParams:ModifierParameters = {
		songTime: 0,
		hitTime: 0,
		distance: 0,
		curBeat: 0,
		lane: 0,
		player: 0,
		isTapArrow: false
	};
	var _prepPlayer:Int = -1;
	var _hasRot:Bool = false;
	var _m00:Float = 1;
	var _m01:Float = 0;
	var _m02:Float = 0;
	var _m10:Float = 0;
	var _m11:Float = 1;
	var _m12:Float = 0;
	var _m20:Float = 0;
	var _m21:Float = 0;
	var _m22:Float = 1;

	public function new(pf) {
		super(pf);

		final rn = getRotateName();
		_rotXID = findID(rn + 'X');
		_rotYID = findID(rn + 'Y');
		_rotZID = findID(rn + 'Z');
		_fmHasVis = false;
		_fmSkipShouldRun = true;
		_fmHasPrepare = true;
	}

	override public function prepareFrame(player:Int, songTime:Float, curBeat:Float):Void {
		_prepPlayer = player;
		final angleX = getUnsafe(_rotXID, player);
		final angleY = getUnsafe(_rotYID, player);
		final angleZ = getUnsafe(_rotZID, player);
		if (!ModchartUtil.buildRotationQuaternion(angleX, angleY, angleZ, _prepQ)) {
			_hasRot = false;
			return;
		}
		_hasRot = true;
		_prepParams.player = player;
		_prepParams.songTime = songTime;
		_prepParams.curBeat = curBeat;
		writeOrigin(null, _prepParams, _originVec);

		final qx = _prepQ.x;
		final qy = _prepQ.y;
		final qz = _prepQ.z;
		final qw = _prepQ.w;
		final xx = qx * qx;
		final yy = qy * qy;
		final zz = qz * qz;
		final xy = qx * qy;
		final xz = qx * qz;
		final yz = qy * qz;
		final wx = qw * qx;
		final wy = qw * qy;
		final wz = qw * qz;
		_m00 = 1 - 2 * (yy + zz);
		_m01 = 2 * (xy - wz);
		_m02 = 2 * (xz + wy);
		_m10 = 2 * (xy + wz);
		_m11 = 1 - 2 * (xx + zz);
		_m12 = 2 * (yz - wx);
		_m20 = 2 * (xz - wy);
		_m21 = 2 * (yz + wx);
		_m22 = 1 - 2 * (xx + yy);
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final player = params.player;

		if (@:privateAccess pf.modifiers._frameActive && _prepPlayer == player) {
			if (!_hasRot)
				return curPos;
			final ox = _originVec.x;
			final oy = _originVec.y;
			final oz = _originVec.z;
			final dx = curPos.x - ox;
			final dy = curPos.y - oy;
			final dz = curPos.z - oz;
			curPos.x = _m00 * dx + _m01 * dy + _m02 * dz + ox;
			curPos.y = _m10 * dx + _m11 * dy + _m12 * dz + oy;
			curPos.z = _m20 * dx + _m21 * dy + _m22 * dz + oz;
			return curPos;
		}

		final angleX = getUnsafe(_rotXID, player);
		final angleY = getUnsafe(_rotYID, player);
		final angleZ = getUnsafe(_rotZID, player);

		if (angleX == 0 && angleY == 0 && angleZ == 0)
			return curPos;

		writeOrigin(curPos, params, _originVec);
		curPos.x -= _originVec.x;
		curPos.y -= _originVec.y;
		curPos.z -= _originVec.z;
		ModchartUtil.rotate3DVectorInto(curPos, angleX, angleY, angleZ, curPos);
		curPos.x += _originVec.x;
		curPos.y += _originVec.y;
		curPos.z += _originVec.z;
		return curPos;
	}

	public function writeOrigin(curPos:Vector3, params:ModifierParameters, out:Vector3):Vector3 {
		final kCount = @:privateAccess pf.modifiers._frameActive ? pf.modifiers._frameKeyCount : getKeyCount(params.player);
		final fixedLane = Math.round(kCount * .5);
		final halfH = @:privateAccess pf.modifiers._frameActive ? pf.modifiers._frameHalfH : (FlxG.height * 0.5);
		out.setTo(getReceptorX(fixedLane, params.player), halfH, 0);
		return out;
	}

	public function getOrigin(curPos:Vector3, params:ModifierParameters):Vector3 {
		return writeOrigin(curPos, params, new Vector3());
	}

	public function getRotateName():String
		return 'rotate';

	override public function isEnabled(player:Int):Bool
		return getUnsafe(_rotXID, player) != 0 || getUnsafe(_rotYID, player) != 0 || getUnsafe(_rotZID, player) != 0;

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
