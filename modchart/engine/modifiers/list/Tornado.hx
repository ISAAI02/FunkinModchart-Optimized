package modchart.engine.modifiers.list;

import flixel.math.FlxMath;
import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;
import modchart.backend.util.ModchartUtil;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Tornado extends Modifier {
	var tornadoID:Int;

	public function new(pf) {
		super(pf);
		tornadoID = findID('tornado');
		_fmHasVis = false;
		_fmSkipShouldRun = true;
	}

	// math from open itg
	// hmm, looks familiar.... isnt this invert sine?
	override public function render(pos:Vector3, params:ModifierParameters) {
		final tornado = getUnsafe(tornadoID, params.player);

		if (tornado == 0)
			return pos;

		final fXOffset = ((ARROW_SIZE * 1.5) - (ARROW_SIZE * params.lane));
		final fMinX = -fXOffset;
		final fMaxX = fXOffset;
		final fRealPixelOffset = fXOffset;
		final fPositionBetween = scale(fRealPixelOffset, fMinX, fMaxX, -1, 1);

		var fRads = Math.acos(fPositionBetween);
		fRads += (params.distance * 0.8) * 6 / HEIGHT;

		final fAdjustedPixelOffset = scale(cos(fRads), -1, 1, fMinX, fMaxX);

		pos.x -= (fAdjustedPixelOffset - fRealPixelOffset) * tornado;

		return pos;
	}

	inline function scale(x:Float, l1:Float, h1:Float, l2:Float, h2:Float) {
		return (x - l1) * (h2 - l2) / (h1 - l1) + l2;
	}

	override public function isEnabled(player:Int):Bool
		return getUnsafe(tornadoID, player) != 0;

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
