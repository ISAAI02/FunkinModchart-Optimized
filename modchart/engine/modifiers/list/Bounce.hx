package modchart.engine.modifiers.list;

import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Bounce extends Modifier {
	var bID:Int;
	var bXID:Int;
	var bYID:Int;
	var bZID:Int;
	var bSpeedID:Int;
	var bOffsetID:Int;

	public function new(pf) {
		super(pf);
		bID = findID('bounce');
		bXID = findID('bounceX');
		bYID = findID('bounceY');
		bZID = findID('bounceZ');
		bSpeedID = findID('bounceSpeed');
		bOffsetID = findID('bounceOffset');
		_fmHasVis = false;
		_fmSkipShouldRun = true;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final player = params.player;
		final xVal = getUnsafe(bXID, player);
		final yVal = getUnsafe(bID, player) + getUnsafe(bYID, player);
		final zVal = getUnsafe(bZID, player);

		if (xVal == 0 && yVal == 0 && zVal == 0)
			return curPos;

		final speed = getUnsafe(bSpeedID, player);
		final offset = getUnsafe(bOffsetID, player);

		final bounce = Math.abs(sin((params.curBeat + offset) * (1 + speed) * Math.PI)) * ARROW_SIZE;

		curPos.x += bounce * xVal;
		curPos.y += bounce * yVal;
		curPos.z += bounce * zVal;

		return curPos;
	}

	override public function isEnabled(player:Int):Bool
		return getUnsafe(bXID, player) != 0 || (getUnsafe(bID, player) + getUnsafe(bYID, player)) != 0 || getUnsafe(bZID, player) != 0;

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
