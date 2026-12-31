package modchart.engine.modifiers.list;

import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Invert extends Modifier {
	var invID = 0;
	var flpID = 0;

	public function new(pf) {
		super(pf);

		invID = findID('invert');
		flpID = findID('flip');
		_fmHasVis = false;
		_fmSkipShouldRun = true;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final player = params.player;
		final inv = getUnsafe(invID, player);
		final flp = getUnsafe(flpID, player);
		if (inv == 0 && flp == 0)
			return curPos;

		final invert = -(params.lane % 2 - 0.5) * 2;
		final flip = (params.lane - 1.5) * -2;

		curPos.x += ARROW_SIZE * (invert * inv + flip * flp);

		return curPos;
	}

	override public function isEnabled(player:Int):Bool
		return getUnsafe(invID, player) != 0 || getUnsafe(flpID, player) != 0;

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
