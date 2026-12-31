package modchart.engine.modifiers.list;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Drunk extends Modifier {
	var dID:Int;

	var dXID:Int;
	var dYID:Int;
	var dZID:Int;

	var dS:Int;
	var dP:Int;
	var dO:Int;

	var _prepPlayer:Int = -1;
	var _xVal:Float = 0;
	var _yVal:Float = 0;
	var _zVal:Float = 0;
	var _timeTerm:Float = 0;
	var _laneStep:Float = 0;
	var _distScale:Float = 0;
	var _halfArrow:Float = 0;

	public function new(pf) {
		super(pf);

		dID = findID('drunk');

		dXID = findID('drunkx');
		dYID = findID('drunky');
		dZID = findID('drunkz');

		dS = findID('drunkSpeed');
		dP = findID('drunkPeriod');
		dO = findID('drunkOffset');
		_fmHasVis = false;
		_fmSkipShouldRun = true;
		_fmHasPrepare = true;
	}

	override public function prepareFrame(player:Int, songTime:Float, curBeat:Float):Void {
		_prepPlayer = player;
		_xVal = getUnsafe(dID, player) + getUnsafe(dXID, player);
		_yVal = getUnsafe(dYID, player);
		_zVal = getUnsafe(dZID, player);
		if (_xVal == 0 && _yVal == 0 && _zVal == 0)
			return;
		final speed = getUnsafe(dS, player);
		final period = getUnsafe(dP, player);
		final offset = getUnsafe(dO, player);
		_timeTerm = songTime * 0.001 * (1 + speed);
		_laneStep = (offset * 0.2) + 0.2;
		_distScale = ((period * 10) + 10) / HEIGHT;
		_halfArrow = ARROW_SIZE * 0.5;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final player = params.player;
		var xVal:Float;
		var yVal:Float;
		var zVal:Float;
		var shift:Float;
		var halfArrow:Float;

		if (@:privateAccess pf.modifiers._frameActive && _prepPlayer == player) {
			xVal = _xVal;
			yVal = _yVal;
			zVal = _zVal;
			if (xVal == 0 && yVal == 0 && zVal == 0)
				return curPos;
			shift = _timeTerm + params.lane * _laneStep + params.distance * _distScale;
			halfArrow = _halfArrow;
		} else {
			xVal = getUnsafe(dID, player) + getUnsafe(dXID, player);
			yVal = getUnsafe(dYID, player);
			zVal = getUnsafe(dZID, player);
			if (xVal == 0 && yVal == 0 && zVal == 0)
				return curPos;
			final speed = getUnsafe(dS, player);
			final period = getUnsafe(dP, player);
			final offset = getUnsafe(dO, player);
			shift = params.songTime * 0.001 * (1 + speed) + params.lane * ((offset * 0.2) + 0.2) + params.distance * ((period * 10) + 10) / HEIGHT;
			halfArrow = ARROW_SIZE * 0.5;
		}

		final drunk = cos(shift) * halfArrow;
		curPos.x += drunk * xVal;
		curPos.y += drunk * yVal;
		curPos.z += drunk * zVal;

		return curPos;
	}

	override public function isEnabled(player:Int):Bool
		return (getUnsafe(dID, player) + getUnsafe(dXID, player)) != 0 || getUnsafe(dYID, player) != 0 || getUnsafe(dZID, player) != 0;

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
