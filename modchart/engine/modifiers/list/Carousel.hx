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
	}

	override public function isEnabled(player:Int):Bool
		return getUnsafe(carouselID, player) != 0;

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final player = params.player;
		final carouselVal = getUnsafe(carouselID, player);

		if (carouselVal == 0)
			return curPos;

		var speed = getUnsafe(carouselSpeedID, player);
		if (speed == 0)
			speed = 1.0;

		final carouselOffset = params.songTime * 0.001 * Math.abs(speed) * ARROW_SIZE * carouselVal;
		final spacing = ARROW_SIZE * 2;
		var wrapStart = getUnsafe(carouselStartID, player);
		var wrapEnd = getUnsafe(carouselEndID, player);

		if (Math.isNaN(wrapStart))
			wrapStart = -spacing;
		if (Math.isNaN(wrapEnd))
			wrapEnd = WIDTH + spacing;
		if (wrapEnd <= wrapStart)
			wrapEnd = wrapStart + 1;

		final wrapWidth = wrapEnd - wrapStart;
		var shifted = (curPos.x + carouselOffset - wrapStart) % wrapWidth;
		if (shifted < 0)
			shifted += wrapWidth;

		curPos.x = wrapStart + shifted;
		return curPos;
	}

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
