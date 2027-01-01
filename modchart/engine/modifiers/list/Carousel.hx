package modchart.engine.modifiers.list;

import modchart.backend.core.ModifierParameters;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Carousel extends Modifier {
	var carouselID:Int;
	var carouselSpeedID:Int;
	var carouselStartID:Int;
	var carouselEndID:Int;

	var _prepPlayer:Int = -1;
	var _val:Float = 0;
	var _offset:Float = 0;
	var _wrapStart:Float = 0;
	var _wrapWidth:Float = 1;
	var _invWrapWidth:Float = 1;

	public function new(pf) {
		super(pf);

		carouselID = findID('carousel');
		carouselSpeedID = findID('carouselspeed');
		carouselStartID = findID('carouselstart');
		carouselEndID = findID('carouselend');

		setPercent('carouselstart', Math.NaN, -1);
		setPercent('carouselend', Math.NaN, -1);
		_fmHasVis = false;
		_fmSkipShouldRun = true;
		_fmHasPrepare = true;
	}

	inline function computeParams(player:Int, songTime:Float):Void {
		_val = getUnsafe(carouselID, player);
		if (_val == 0)
			return;
		var speed = getUnsafe(carouselSpeedID, player);
		if (speed == 0)
			speed = 1.0;
		_offset = songTime * 0.001 * Math.abs(speed) * ARROW_SIZE * _val;
		final spacing = ARROW_SIZE * 2;
		var ws = getUnsafe(carouselStartID, player);
		var we = getUnsafe(carouselEndID, player);
		if (Math.isNaN(ws))
			ws = -spacing;
		if (Math.isNaN(we))
			we = WIDTH + spacing;
		if (we <= ws)
			we = ws + 1;
		_wrapStart = ws;
		_wrapWidth = we - ws;
		_invWrapWidth = 1.0 / _wrapWidth;
	}

	override public function prepareFrame(player:Int, songTime:Float, curBeat:Float):Void {
		_prepPlayer = player;
		computeParams(player, songTime);
	}

	override public function isEnabled(player:Int):Bool
		return getUnsafe(carouselID, player) != 0;

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final player = params.player;
		if (!(@:privateAccess pf.modifiers._frameActive && _prepPlayer == player))
			computeParams(player, params.songTime);

		if (_val == 0)
			return curPos;

		// Branchless, fmod-free wrap using precomputed 1 / wrapWidth
		final t = (curPos.x + _offset - _wrapStart) * _invWrapWidth;
		curPos.x = _wrapStart + (t - Math.floor(t)) * _wrapWidth;
		return curPos;
	}

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
