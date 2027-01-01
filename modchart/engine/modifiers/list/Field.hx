package modchart.engine.modifiers.list;

import modchart.backend.core.ModifierParameters;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Field extends Modifier {
	var xID:Int;
	var yID:Int;
	var zID:Int;
	var scaleID:Int;
	var scaleXID:Int;
	var scaleYID:Int;

	var _prepPlayer:Int = -1;
	var _x:Float = 0;
	var _y:Float = 0;
	var _z:Float = 0;
	var _sx:Float = 1;
	var _sy:Float = 1;
	var _hasScale:Bool = false;
	var _cx:Float = 640;
	var _cy:Float = 360;

	public function new(pf) {
		super(pf);

		xID = findID('fieldx');
		yID = findID('fieldy');
		zID = findID('fieldz');
		scaleID = findID('fieldscale');
		scaleXID = findID('fieldscalex');
		scaleYID = findID('fieldscaley');
		_cx = WIDTH * 0.5;
		_cy = HEIGHT * 0.5;
		_fmHasVis = false;
		_fmSkipShouldRun = true;
		_fmHasPrepare = true;
	}

	inline function computeParams(player:Int):Void {
		_x = getUnsafe(xID, player);
		_y = getUnsafe(yID, player);
		_z = getUnsafe(zID, player);
		final s = getUnsafe(scaleID, player);
		_sx = 1.0 + s + getUnsafe(scaleXID, player);
		_sy = 1.0 + s + getUnsafe(scaleYID, player);
		_hasScale = (_sx != 1.0 || _sy != 1.0);
	}

	override public function prepareFrame(player:Int, songTime:Float, curBeat:Float):Void {
		_prepPlayer = player;
		computeParams(player);
	}

	override public function isEnabled(player:Int):Bool {
		return getUnsafe(xID, player) != 0 || getUnsafe(yID, player) != 0 || getUnsafe(zID, player) != 0
			|| getUnsafe(scaleID, player) != 0 || getUnsafe(scaleXID, player) != 0 || getUnsafe(scaleYID, player) != 0;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final player = params.player;
		if (!(@:privateAccess pf.modifiers._frameActive && _prepPlayer == player))
			computeParams(player);

		if (_hasScale) {
			curPos.x = _cx + (curPos.x - _cx) * _sx;
			curPos.y = _cy + (curPos.y - _cy) * _sy;
		}
		curPos.x += _x;
		curPos.y += _y;
		curPos.z += _z;
		return curPos;
	}

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
