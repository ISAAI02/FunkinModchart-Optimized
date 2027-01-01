package modchart.engine.modifiers.list;

import modchart.Manager;
import modchart.backend.core.ModifierParameters;
import modchart.backend.core.VisualParameters;

/**
 * Cross-platform Lua/HScript custom modifier (PC, Android, Xbox UWP `winrt`).
 *
 * Avoids importing `linc_luajit` directly so `funkin-modchart` stays engine-agnostic.
 * Lua bridges pass primitives (`x, y, z, distance, songTime, curBeat, lane, player, percent`)
 * and receive `[x, y, z]`, minimizing GC pressure on Xbox/Android.
 */
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class LuaModifier extends Modifier {
	public var modName:String = 'luamodifier';
	public var percentID:Int = -1;

	/** Primitive-only Lua callback: (x, y, z, distance, songTime, curBeat, lane, player, percent) -> [x, y, z] */
	public var luaRender:Null<(Float, Float, Float, Float, Float, Float, Int, Int, Float) -> Array<Float>> = null;

	/** Optional fast HScript/Haxe callback (zero marshaling) */
	public var fastRender:Null<(Vector3, ModifierParameters, Float) -> Vector3> = null;

	/** Optional visuals callback */
	public var fastVisuals:Null<(VisualParameters, ModifierParameters, Float) -> VisualParameters> = null;

	var _prepPlayer:Int = -1;
	var _prepPercent:Float = 0;

	public function new(pf, ?name:String) {
		super(pf);
		if (name != null && name.length > 0)
			modName = name;
		if (pf != null)
			percentID = findID(modName);
		_fmSkipShouldRun = true;
		_fmHasPrepare = true;
		_fmHasVis = (fastVisuals != null);
	}

	/** Creates and registers a named LuaModifier on `Manager.instance` (all fields if `field == -1`). */
	public static function create(
		name:String,
		?renderCb:(Float, Float, Float, Float, Float, Float, Int, Int, Float) -> Array<Float>,
		?fastRenderCb:(Vector3, ModifierParameters, Float) -> Vector3,
		?visualsCb:(VisualParameters, ModifierParameters, Float) -> VisualParameters,
		field:Int = -1
	):Null<LuaModifier> {
		if (Manager.instance == null || name == null || name.length == 0)
			return null;
		final pfs = Manager.instance.playfields;
		final pf = (pfs != null && pfs.length > 0)
			? pfs[(field >= 0 && field < pfs.length) ? field : 0]
			: null;
		final mod = new LuaModifier(pf, name);
		mod.luaRender = renderCb;
		mod.fastRender = fastRenderCb;
		mod.setVisualsCallback(visualsCb);
		Manager.instance.addScriptedModifier(name, mod, field);
		return mod;
	}

	public inline function setRenderCallback(cb:(Float, Float, Float, Float, Float, Float, Int, Int, Float) -> Array<Float>):Void {
		luaRender = cb;
		_fmHasPos = (luaRender != null || fastRender != null);
	}

	public inline function setVisualsCallback(cb:(VisualParameters, ModifierParameters, Float) -> VisualParameters):Void {
		fastVisuals = cb;
		_fmHasVis = (fastVisuals != null);
	}

	override public function prepareFrame(player:Int, songTime:Float, curBeat:Float):Void {
		if (percentID < 0 && pf != null)
			percentID = findID(modName);
		_prepPlayer = player;
		_prepPercent = percentID >= 0 ? getUnsafe(percentID, player) : 0;
	}

	override public function isEnabled(player:Int):Bool {
		if (percentID < 0 && pf != null)
			percentID = findID(modName);
		if (percentID < 0)
			return false;
		if (luaRender == null && fastRender == null && fastVisuals == null)
			return false;
		return getUnsafe(percentID, player) != 0;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final player = params.player;
		final pct = (@:privateAccess pf.modifiers._frameActive && _prepPlayer == player)
			? _prepPercent
			: (percentID >= 0 ? getUnsafe(percentID, player) : 0);

		if (pct == 0)
			return curPos;

		if (fastRender != null) {
			final res = fastRender(curPos, params, pct);
			if (res != null)
				return res;
		}
		if (luaRender != null) {
			final out = luaRender(curPos.x, curPos.y, curPos.z, params.distance, params.songTime, params.curBeat, params.lane, player, pct);
			if (out != null && out.length >= 3) {
				curPos.x = out[0];
				curPos.y = out[1];
				curPos.z = out[2];
			}
		}
		return curPos;
	}

	override public function visuals(data:VisualParameters, params:ModifierParameters):VisualParameters {
		if (fastVisuals == null)
			return data;
		final player = params.player;
		final pct = (@:privateAccess pf.modifiers._frameActive && _prepPlayer == player)
			? _prepPercent
			: (percentID >= 0 ? getUnsafe(percentID, player) : 0);
		if (pct == 0)
			return data;
		final res = fastVisuals(data, params, pct);
		return res != null ? res : data;
	}

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
