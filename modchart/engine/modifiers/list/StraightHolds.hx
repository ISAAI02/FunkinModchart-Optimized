package modchart.engine.modifiers.list;

/**
 * Built-in placeholder so `addModifier('straightHolds')` succeeds without warnings.
 * The actual straight-hold flattening runs directly inside `HoldRenderer`
 * (zero overhead when `straightHolds == 0`, and actually skips intermediate
 * `getPath` evaluations when `straightHolds >= 1`).
 */
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class StraightHolds extends Modifier {
	public function new(pf) {
		super(pf);
		findID('straightHolds');
		_fmHasPos = false;
		_fmHasVis = false;
		_fmSkipShouldRun = true;
	}

	override public function isEnabled(player:Int):Bool
		return false;
}
