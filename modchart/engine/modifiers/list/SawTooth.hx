package modchart.engine.modifiers.list;

import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class SawTooth extends Modifier {
	var sawID:Int;
	var sawPeriodID:Int;

	public function new(pf) {
		super(pf);
		sawID = findID('sawtooth');
		sawPeriodID = findID('sawtoothPeriod');
		_fmHasVis = false;
		_fmSkipShouldRun = true;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final player = params.player;
		final val = getUnsafe(sawID, player);
		if (val == 0)
			return curPos;

		final period = 1 + getUnsafe(sawPeriodID, player);
		final ratio = (0.5 / period * params.distance) / ARROW_SIZE;
		curPos.x += (val * ARROW_SIZE) * (ratio - Math.floor(ratio));

		return curPos;
	}

	override public function isEnabled(player:Int):Bool
		return getUnsafe(sawID, player) != 0;

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
