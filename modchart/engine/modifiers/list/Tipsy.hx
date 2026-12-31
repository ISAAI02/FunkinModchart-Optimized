package modchart.engine.modifiers.list;

import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Tipsy extends Modifier {
	var tipsyID:Int;
	var tipsyXID:Int;
	var tipsyYID:Int;
	var tipsyZID:Int;
	var tipsySpeedID:Int;
	var tipsyOffsetID:Int;

	public function new(pf) {
		super(pf);

		tipsyID = findID('tipsy');
		tipsyXID = findID('tipsyX');
		tipsyYID = findID('tipsyY');
		tipsyZID = findID('tipsyZ');
		tipsySpeedID = findID('tipsySpeed');
		tipsyOffsetID = findID('tipsyOffset');
		_fmHasVis = false;
		_fmSkipShouldRun = true;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final player = params.player;

		final xVal = getUnsafe(tipsyXID, player);
		final yVal = getUnsafe(tipsyID, player) + getUnsafe(tipsyYID, player);
		final zVal = getUnsafe(tipsyZID, player);

		if (xVal == 0 && yVal == 0 && zVal == 0)
			return curPos;

		final speed = getUnsafe(tipsySpeedID, player);
		final offset = getUnsafe(tipsyOffsetID, player);

		final tipsy = cos(params.songTime * 0.001 * (speed * 1.2 + 1.2) + params.lane * (offset * 1.8 + 1.8)) * ARROW_SIZE * .4;

		curPos.x += xVal * tipsy;
		curPos.y += yVal * tipsy;
		curPos.z += zVal * tipsy;

		return curPos;
	}

	override public function isEnabled(player:Int):Bool
		return getUnsafe(tipsyXID, player) != 0 || (getUnsafe(tipsyID, player) + getUnsafe(tipsyYID, player)) != 0 || getUnsafe(tipsyZID, player) != 0;

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
