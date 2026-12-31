package modchart.engine.modifiers.list;

import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class SchmovinTipsy extends Modifier {
	var tipsyID:Int;

	public function new(pf) {
		super(pf);
		tipsyID = findID('schmovinTipsy');
		_fmHasVis = false;
		_fmSkipShouldRun = true;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final perc = getUnsafe(tipsyID, params.player);
		if (perc == 0)
			return curPos;

		curPos.y += sin(params.curBeat * 0.25 * Math.PI + params.lane) * ARROW_SIZEDIV2 * perc;
		return curPos;
	}

	override public function isEnabled(player:Int):Bool
		return getUnsafe(tipsyID, player) != 0;

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
