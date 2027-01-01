package modchart.engine.modifiers.list;

/**
 * Built-in placeholder so `addModifier('orient')` succeeds without warnings.
 * The actual orient tangent rotation runs directly inside `ArrowRenderer`
 * for visible arrows only (zero extra `ModifierGroup.getPath` overhead).
 */
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Orient extends Modifier {
	public function new(pf) {
		super(pf);
		findID('orient');
		_fmHasPos = false;
		_fmHasVis = false;
		_fmSkipShouldRun = true;
	}

	override public function isEnabled(player:Int):Bool
		return false;
}
