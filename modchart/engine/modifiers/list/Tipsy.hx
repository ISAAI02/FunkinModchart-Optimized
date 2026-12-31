package modchart.engine.modifiers.list;

import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Tipsy extends Modifier {
	var tipsyID:Int;
	var tipsyXID:Int;
	var tipsyYID:Int;
	var tipsyZID:Int;
	var tipsySpeedID:Int;
	var tipsyOffsetID:Int;

	var _prepPlayer:Int = -1;
	var _xVal:Float = 0;
	var _yVal:Float = 0;
	var _zVal:Float = 0;
	var _timeTerm:Float = 0;
	var _laneStep:Float = 0;
	var _tipScale:Float = 0;

	public function new(pf) {
		super(pf);

		tipsyID = findID('tipsy');
		tipsyXID = findID('tipsyX');
		tipsyYID = findID('tipsyY');
		tipsyZID = findID('tipsyZ');
		tipsySpeedID = findID('tipsySpeed');
		tipsyOffsetID = findID('tipsyOffset');
		_fmHasVis = false;
		_fmSkipShouldRun = true;
		_fmHasPrepare = true;
	}

	override public function prepareFrame(player:Int, songTime:Float, curBeat:Float):Void {
		_prepPlayer = player;
		_xVal = getUnsafe(tipsyXID, player);
		_yVal = getUnsafe(tipsyID, player) + getUnsafe(tipsyYID, player);
		_zVal = getUnsafe(tipsyZID, player);
		if (_xVal == 0 && _yVal == 0 && _zVal == 0)
			return;
		final speed = getUnsafe(tipsySpeedID, player);
		final offset = getUnsafe(tipsyOffsetID, player);
		_timeTerm = songTime * 0.001 * (speed * 1.2 + 1.2);
		_laneStep = offset * 1.8 + 1.8;
		_tipScale = ARROW_SIZE * 0.4;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final player = params.player;
		var xVal:Float;
		var yVal:Float;
		var zVal:Float;
		var tipsy:Float;

		if (@:privateAccess pf.modifiers._frameActive && _prepPlayer == player) {
			xVal = _xVal;
			yVal = _yVal;
			zVal = _zVal;
			if (xVal == 0 && yVal == 0 && zVal == 0)
				return curPos;
			tipsy = cos(_timeTerm + params.lane * _laneStep) * _tipScale;
		} else {
			xVal = getUnsafe(tipsyXID, player);
			yVal = getUnsafe(tipsyID, player) + getUnsafe(tipsyYID, player);
			zVal = getUnsafe(tipsyZID, player);
			if (xVal == 0 && yVal == 0 && zVal == 0)
				return curPos;
			final speed = getUnsafe(tipsySpeedID, player);
			final offset = getUnsafe(tipsyOffsetID, player);
			tipsy = cos(params.songTime * 0.001 * (speed * 1.2 + 1.2) + params.lane * (offset * 1.8 + 1.8)) * ARROW_SIZE * .4;
		}

		curPos.x += xVal * tipsy;
		curPos.y += yVal * tipsy;
		curPos.z += zVal * tipsy;

		return curPos;
	}

	override public function isEnabled(player:Int):Bool
		return getUnsafe(tipsyXID, player) != 0 || (getUnsafe(tipsyID, player) + getUnsafe(tipsyYID, player)) != 0 || getUnsafe(tipsyZID, player) != 0;

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
