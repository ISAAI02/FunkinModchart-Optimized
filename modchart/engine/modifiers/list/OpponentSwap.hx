package modchart.engine.modifiers.list;

import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;
import modchart.backend.util.ModchartUtil;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class OpponentSwap extends Modifier {
	var swapID:Int;

	public function new(pf) {
		super(pf);
		swapID = findID('opponentSwap');
		_fmHasVis = false;
		_fmSkipShouldRun = true;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final player = params.player;
		final perc = getUnsafe(swapID, player);

		if (perc == 0)
			return curPos;

		final distX = WIDTH * .5;
		curPos.x -= distX * ModchartUtil.sign((player + 1) * 2 - 3) * perc;
		return curPos;
	}

	override public function isEnabled(player:Int):Bool
		return getUnsafe(swapID, player) != 0;

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
