package modchart.engine.modifiers.list;

import modchart.backend.core.ModifierParameters;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Digital extends Modifier {
	var baseID:Int;
	var xID:Int;
	var yID:Int;
	var zID:Int;
	var speedID:Int;
	var periodID:Int;
	var offsetID:Int;
	var stepsID:Int;

	var _prepPlayer:Int = -1;
	var _xAmp:Float = 0;
	var _yAmp:Float = 0;
	var _zAmp:Float = 0;
	var _timeTerm:Float = 0;
	var _distScale:Float = 0;
	var _steps:Float = 4;
	var _invSteps:Float = 0.25;

	public function new(pf) {
		super(pf);

		baseID = findID('digital');
		xID = findID('digitalx');
		yID = findID('digitaly');
		zID = findID('digitalz');
		speedID = findID('digitalspeed');
		periodID = findID('digitalperiod');
		offsetID = findID('digitaloffset');
		stepsID = findID('digitalsteps');
		_fmHasVis = false;
		_fmSkipShouldRun = true;
		_fmHasPrepare = true;
	}

	inline function computeParams(player:Int, songTime:Float):Void {
		final half = ARROW_SIZE * 0.5;
		_xAmp = (getUnsafe(baseID, player) + getUnsafe(xID, player)) * half;
		_yAmp = getUnsafe(yID, player) * half;
		_zAmp = getUnsafe(zID, player) * half;
		if (_xAmp == 0 && _yAmp == 0 && _zAmp == 0)
			return;
		final speed = getUnsafe(speedID, player);
		final period = getUnsafe(periodID, player);
		final offset = getUnsafe(offsetID, player);
		var steps = getUnsafe(stepsID, player);
		if (steps < 1.0) steps = 4.0;
		_timeTerm = songTime * 0.001 * (1.0 + speed) + offset;
		_distScale = ((period * 10.0) + 10.0) / HEIGHT;
		_steps = steps;
		_invSteps = 1.0 / steps;
	}

	override public function prepareFrame(player:Int, songTime:Float, curBeat:Float):Void {
		_prepPlayer = player;
		computeParams(player, songTime);
	}

	override public function isEnabled(player:Int):Bool
		return (getUnsafe(baseID, player) + getUnsafe(xID, player)) != 0 || getUnsafe(yID, player) != 0 || getUnsafe(zID, player) != 0;

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final player = params.player;
		if (!(@:privateAccess pf.modifiers._frameActive && _prepPlayer == player))
			computeParams(player, params.songTime);

		if (_xAmp == 0 && _yAmp == 0 && _zAmp == 0)
			return curPos;

		final wave = sin(_timeTerm + params.distance * _distScale + params.lane * 0.35);
		final stepped = Math.floor(wave * _steps) * _invSteps;
		curPos.x += stepped * _xAmp;
		curPos.y += stepped * _yAmp;
		curPos.z += stepped * _zAmp;
		return curPos;
	}

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
