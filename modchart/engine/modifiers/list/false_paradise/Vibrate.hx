package modchart.engine.modifiers.list.false_paradise;

import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Vibrate extends Modifier {
	var vibID:Int;

	public function new(pf) {
		super(pf);
		vibID = findID('vibrate');
		_fmHasVis = false;
		_fmSkipShouldRun = true;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final vib = getUnsafe(vibID, params.player);
		curPos.x += (Math.random() - 0.5) * vib * 20;
		curPos.y += (Math.random() - 0.5) * vib * 20;

		return curPos;
	}

	override public function isEnabled(player:Int):Bool
		return getUnsafe(vibID, player) != 0;

	override public function shouldRun(params:ModifierParameters):Bool
		return getUnsafe(vibID, params.player) != 0;
}
