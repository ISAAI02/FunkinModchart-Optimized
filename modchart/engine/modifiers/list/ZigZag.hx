package modchart.engine.modifiers.list;

import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class ZigZag extends Modifier {
	var zigzagID:Int;

	public function new(pf) {
		super(pf);
		zigzagID = findID('zigZag');
		_fmHasVis = false;
		_fmSkipShouldRun = true;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final zigzag = getUnsafe(zigzagID, params.player);

		if (zigzag == 0)
			return curPos;

		final theta = -params.distance / ARROW_SIZE * Math.PI;
		final outRelative = Math.acos(cos(theta + Math.PI / 2)) / Math.PI * 2 - 1;

		curPos.x += outRelative * ARROW_SIZEDIV2 * zigzag;

		return curPos;
	}

	override public function isEnabled(player:Int):Bool
		return getUnsafe(zigzagID, player) != 0;

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
