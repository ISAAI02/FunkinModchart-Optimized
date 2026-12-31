package modchart.engine.modifiers.list.false_paradise;

import flixel.math.FlxAngle;
import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Wiggle extends Modifier {
	var wiggleID:Int;
	var rotateZID:Int;

	public function new(pf) {
		super(pf);
		wiggleID = findID('wiggle');
		rotateZID = findID('rotateZ');
		_fmHasVis = false;
		_fmSkipShouldRun = true;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final wiggle = getUnsafe(wiggleID, params.player);
		curPos.x += sin(params.curBeat) * wiggle * 20;
		curPos.y += sin(params.curBeat + 1) * wiggle * 20;

		setUnsafe(rotateZID, (sin(params.curBeat) * 0.2 * wiggle) * FlxAngle.TO_DEG);

		return curPos;
	}

	override public function isEnabled(player:Int):Bool
		return getUnsafe(wiggleID, player) != 0;

	override public function shouldRun(params:ModifierParameters):Bool
		return getUnsafe(wiggleID, params.player) != 0;
}
