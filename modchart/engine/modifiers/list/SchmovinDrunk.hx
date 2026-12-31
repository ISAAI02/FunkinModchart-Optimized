package modchart.engine.modifiers.list;

import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class SchmovinDrunk extends Modifier {
	static inline final thtdiv:Float = 1 / 222;
	var drunkID:Int;

	public function new(pf) {
		super(pf);
		drunkID = findID('schmovinDrunk');
		_fmHasVis = false;
		_fmSkipShouldRun = true;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final perc = getUnsafe(drunkID, params.player);
		if (perc == 0)
			return curPos;

		final phaseShift = params.lane * 0.5 + (params.distance * thtdiv) * Math.PI;
		curPos.x += sin(params.curBeat * .25 * Math.PI + phaseShift) * ARROW_SIZEDIV2 * perc;

		return curPos;
	}

	override public function isEnabled(player:Int):Bool
		return getUnsafe(drunkID, player) != 0;

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
