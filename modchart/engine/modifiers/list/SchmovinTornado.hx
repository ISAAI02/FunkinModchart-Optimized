package modchart.engine.modifiers.list;

import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class SchmovinTornado extends Modifier {
	var tornadoID:Int;

	public function new(pf) {
		super(pf);
		tornadoID = findID('schmovinTornado');
		_fmHasVis = false;
		_fmSkipShouldRun = true;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final tord = getUnsafe(tornadoID, params.player);

		if (tord == 0)
			return curPos;
		final columnShift = params.lane * Math.PI / 3;
		final strumNegator = (-cos(-columnShift) + 1) / 2 * ARROW_SIZE * 3;
		curPos.x += ((-cos((params.distance / 135) - columnShift) + 1) / 2 * ARROW_SIZE * 3 - strumNegator) * tord;

		return curPos;
	}

	override public function isEnabled(player:Int):Bool
		return getUnsafe(tornadoID, player) != 0;

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
