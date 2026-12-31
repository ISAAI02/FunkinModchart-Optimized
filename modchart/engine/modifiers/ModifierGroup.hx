package modchart.engine.modifiers;

import haxe.ds.IntMap;
import haxe.ds.ObjectMap;
import haxe.ds.StringMap;
import haxe.ds.Vector;
import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierOutput;
import modchart.backend.core.ModifierParameters;
import modchart.backend.core.PercentArray;
import modchart.backend.core.VisualParameters;
import modchart.backend.macros.ModifiersMacro;
import modchart.backend.util.ModchartUtil;
import modchart.engine.modifiers.Modifier;
import modchart.engine.modifiers.list.*;
import modchart.engine.modifiers.list.false_paradise.*;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:allow(modchart.engine.Modifier)
final class ModifierGroup {
	/**
	 * A `List` containing all compiled `Modifier` classes.
	 *
	 * This list is generated at compile time using `ModifiersMacro.get()`.
	 * It provides a collection of all available modifiers for use in the system.
	 */
	public static final COMPILED_MODIFIERS = ModifiersMacro.get();

	/**
	 * A 2D array storing percentage values, indexed by hashed string keys.
	 *
	 * **Usage Notes:**
	 * - Do not access `percents` directly, as all keys are hashed into 16-bit integers.
	 * - Use `getPercent(name, player)` to retrieve a value.
	 * - Use `setPercent(name, value, player)` to modify values safely.
	 *
	 * **Hashing Mechanism:**
	 * - Keys are automatically converted to lowercase and hashed into a 16-bit integer.
	 * - This ensures efficient storage and retrieval while avoiding direct string key lookups.
	 */
	public var percents(default, never):PercentArray = new PercentArray();

	/**
	 * A `StringMap` that maps modifier names/identifiers to their corresponding `Modifier` class.
	 * **Note**: This is not actually used internally-
	 */
	public var modifiers(default, never):StringMap<Modifier> = new StringMap();

	/**
	 * The current `PlayField` instance.
	 *
	 * When set, all stored modifiers are updated to reference the new `PlayField` instance.
	 */
	public var playfield(default, set):PlayField;

	public function set_playfield(newPlayfield:PlayField) {
		for (i in 0...__modifierCount) {
			@:privateAccess __sortedModifiers[i].pf = newPlayfield;
		}
		__activePlayer = -1;
		return playfield = newPlayfield;
	}

	@:noCompletion private var __modifierRegistrery:StringMap<Class<Modifier>> = new StringMap();

	@:noCompletion private var __sortedModifiers:Vector<Modifier> = new Vector<Modifier>(32);
	@:noCompletion private var __activePosMods:Vector<Modifier> = new Vector<Modifier>(32);
	@:noCompletion private var __activeVisMods:Vector<Modifier> = new Vector<Modifier>(32);
	@:noCompletion private var __activePosCount:Int = 0;
	@:noCompletion private var __activeVisCount:Int = 0;
	@:noCompletion private var __activePlayer:Int = -1;
	@:noCompletion private var __modifierCount:Int = 0;
	@:noCompletion private var __sortedIDs:Vector<String> = new Vector<String>(32);
	@:noCompletion private var __idCount:Int = 0;

	@:noCompletion public var _frameActive:Bool = false;
	@:noCompletion public var _frameSongTime:Float = 0;
	@:noCompletion public var _frameCurBeat:Float = 0;
	@:noCompletion public var _frameCrochet:Float = 0;
	@:noCompletion public var _frameScrollSpeed:Float = 0;
	@:noCompletion public var _frameKeyCount:Int = 4;
	@:noCompletion public var _frameDownScroll:Bool = false;
	@:noCompletion public var _frameHalfW:Float = 640;
	@:noCompletion public var _frameHalfH:Float = 360;

	public inline function beginFrame(songTime:Float, curBeat:Float, ?crochet:Float = 0, ?scrollSpeed:Float = 0, ?keyCount:Int = 0, ?downScroll:Bool = false):Void {
		_frameActive = true;
		_frameSongTime = songTime;
		_frameCurBeat = curBeat;
		_frameCrochet = crochet > 0 ? crochet : Adapter.instance.getCurrentCrochet();
		_frameScrollSpeed = scrollSpeed != 0 ? scrollSpeed : Adapter.instance.getCurrentScrollSpeed();
		_frameKeyCount = keyCount > 0 ? keyCount : Adapter.instance.getKeyCount();
		_frameDownScroll = keyCount > 0 ? downScroll : Adapter.instance.getDownscroll();
		_frameHalfW = flixel.FlxG.width * 0.5;
		_frameHalfH = flixel.FlxG.height * 0.5;
		__activePlayer = -1;
	}

	public inline function endFrame():Void {
		_frameActive = false;
		__activePlayer = -1;
	}

	@:noCompletion private inline function __rebuildActiveForPlayer(player:Int):Void {
		final mods = __sortedModifiers;
		final len = __modifierCount;
		var pOut = 0;
		var vOut = 0;
		for (i in 0...len) {
			final mod = mods[i];
			if (mod.isEnabled(player)) {
				if (@:privateAccess mod._fmHasPrepare)
					mod.prepareFrame(player, _frameSongTime, _frameCurBeat);
				if (@:privateAccess mod._fmHasPos)
					__activePosMods[pOut++] = mod;
				if (@:privateAccess mod._fmHasVis)
					__activeVisMods[vOut++] = mod;
			}
		}
		__activePosCount = pOut;
		__activeVisCount = vOut;
		__activePlayer = player;
	}

	// Reusable per-call scratch structs to avoid allocations in getPath
	@:noCompletion private var __visualsScratch:VisualParameters = {};
	@:noCompletion private var __argsScratch:ModifierParameters = {
		songTime: 0,
		curBeat: 0,
		hitTime: 0,
		distance: 0,
		lane: 0,
		player: 0,
		isTapArrow: false
	};
	@:noCompletion private var __outputScratch:ModifierOutput = {
		pos: new Vector3(),
		visuals: {}
	};

	@:noCompletion public static inline function fastLower(s:String):String {
		var hasUpper = false;
		final len = s.length;
		for (i in 0...len) {
			final c = StringTools.unsafeCodeAt(s, i);
			if (c >= 65 && c <= 90) {
				hasUpper = true;
				break;
			}
		}
		return hasUpper ? s.toLowerCase() : s;
	}

	inline private function __loadModifiers() {
		for (cls in COMPILED_MODIFIERS) {
			var name = Type.getClassName(cls);
			name = name.substring(name.lastIndexOf('.') + 1, name.length);
			__modifierRegistrery.set(name.toLowerCase(), cast cls);
		}
	}

	public function new(playfield:PlayField) {
		this.playfield = playfield;

		__loadModifiers();
	}

	/**
	 * Computes the transformed position and visual properties of an arrow based on active modifiers.
	 *
	 * @param pos The initial `Vector3` position of the arrow.
	 * @param data The `ArrowData` containing arrow properties such as lane, player, and timing.
	 * @param posDiff (Optional) A positional offset applied to the arrow.
	 * @param allowVis (Optional) If `true`, visual modifications will be applied.
	 * @param allowPos (Optional) If `true`, positional transformations will be applied.
	 * @return A `ModifierOutput` structure containing the modified position and visuals.
	 *
	 * **Processing Steps:**
	 * - Retrieves the current song position and beat.
	 * - Iterates through all active modifiers, applying transformations if conditions are met.
	 * - Adjusts the `z` position based on `Config.Z_SCALE` and projects the final position.
	 * - (Caching is currently disabled but could be re-enabled for optimization.)
	 */
	public inline function getPath(pos:Vector3, data:ArrowData, ?posDiff:Float = 0, ?allowVis:Bool = true, ?allowPos:Bool = true):ModifierOutput {
		final visuals = __visualsScratch;
		visuals.scaleX = 1;
		visuals.scaleY = 1;
		visuals.alpha = 1;
		visuals.glow = 0;
		visuals.glowR = 1;
		visuals.glowG = 1;
		visuals.glowB = 1;
		visuals.angleX = 0;
		visuals.angleY = 0;
		visuals.angleZ = 0;
		visuals.skewX = 0;
		visuals.skewY = 0;

		if (!allowVis && !allowPos) {
			__outputScratch.pos = pos;
			__outputScratch.visuals = visuals;
			return __outputScratch;
		}

		final args = __argsScratch;
		args.songTime = _frameActive ? _frameSongTime : Adapter.instance.getSongPosition();
		args.curBeat = _frameActive ? _frameCurBeat : Adapter.instance.getCurrentBeat();
		args.hitTime = data.hitTime + posDiff;
		args.distance = data.distance + posDiff;
		args.lane = data.lane;
		args.player = data.player;
		args.isTapArrow = data.isTapArrow;

		if (!_frameActive || data.player != __activePlayer)
			__rebuildActiveForPlayer(data.player);

		var curVisuals = visuals;
		if (allowPos) {
			final posMods = __activePosMods;
			final posLen = __activePosCount;
			for (i in 0...posLen) {
				final mod = posMods[i];
				if (@:privateAccess !mod._fmSkipShouldRun && !mod.shouldRun(args))
					continue;
				pos = mod.render(pos, args);
			}
		}
		if (allowVis) {
			final visMods = __activeVisMods;
			final visLen = __activeVisCount;
			for (i in 0...visLen) {
				final mod = visMods[i];
				if (@:privateAccess !mod._fmSkipShouldRun && !mod.shouldRun(args))
					continue;
				curVisuals = mod.visuals(curVisuals, args);
			}
		}
		pos.z *= 0.001 * Config.Z_SCALE;
		playfield.view.transformVectorInto(pos, pos);
		__outputScratch.pos = pos;
		__outputScratch.visuals = curVisuals;
		return __outputScratch;
	}

	public inline function addScriptedModifier(name:String, instance:Modifier)
		__addModifier(name, instance);

	public inline function addModifier(name:String) {
		var lowerName = fastLower(name);
		if (modifiers.exists(lowerName))
			return;

		var modifierClass:Null<Class<Modifier>> = __modifierRegistrery.get(lowerName);
		if (modifierClass == null) {
			trace('$name modifier was not found !');

			return;
		}
		var newModifier = Type.createInstance(modifierClass, [playfield]);
		__addModifier(lowerName, newModifier);
	}

	public inline function getModID(name:String):Int
		return @:privateAccess percents.__hashKey(name);

	public inline function setPercentByID(id:Int, value:Float, player:Int = -1):Void
		__setUnsafe(id, value, player);

	public inline function getPercentByID(id:Int, player:Int):Float
		return __getUnsafe(id, player);

	public inline function setPercent(name:String, value:Float, player:Int = -1) {
		final possiblePercs = percents.get(name);
		final generate = possiblePercs == null;
		final percs = generate ? __getPercentTemplate() : possiblePercs;

		if (player == -1)
			for (_ in 0...percs.length)
				percs[_] = value;
		else
			percs[player] = value;

		// if the percent list already was generated, we dont need to set it again
		if (generate)
			percents.set(name, percs);
		__activePlayer = -1;
	}

	public inline function getPercent(name:String, player:Int):Float {
		final percs = percents.get(name);

		if (percs != null)
			return percs[player];
		return 0;
	}

	inline private function __getUnsafe(id:Int, player:Int) {
		final percs = percents.getUnsafe(id);

		if (percs != null)
			return percs[player];
		return 0;
	}

	inline private function __setUnsafe(id:Int, value:Float, player:Int = -1) {
		var possiblePercs = percents.getUnsafe(id);
		var generate = possiblePercs == null;
		var percs = generate ? __getPercentTemplate() : possiblePercs;

		if (player == -1)
			for (_ in 0...percs.length)
				percs[_] = value;
		else
			percs[player] = value;

		if (generate)
			percents.setUnsafe(id, percs);
		__activePlayer = -1;
	}

	@:noCompletion
	inline private function __addModifier(name:String, modifier:Modifier) {
		modifiers.set(name, modifier);
		@:privateAccess modifier.pf = playfield;

		// update modifier identificators
		if (__idCount > (__sortedIDs.length - 1)) {
			final oldIDs = __sortedIDs.copy();
			__sortedIDs = new Vector<String>(oldIDs.length + 8);

			for (i in 0...oldIDs.length)
				__sortedIDs[i] = oldIDs[i];
		}
		__sortedIDs[__idCount++] = name;

		// update modifier list
		if (__modifierCount > (__sortedModifiers.length - 1)) {
			final oldMods = __sortedModifiers.copy();
			final nextLen = oldMods.length + 8;
			__sortedModifiers = new Vector<Modifier>(nextLen);
			__activePosMods = new Vector<Modifier>(nextLen);
			__activeVisMods = new Vector<Modifier>(nextLen);

			for (i in 0...oldMods.length)
				__sortedModifiers[i] = oldMods[i];
		}
		__sortedModifiers[__modifierCount++] = modifier;
		__activePlayer = -1;
	}

	@:noCompletion
	inline private function __getPercentTemplate():Vector<Float> {
		final vector = new Vector<Float>(Adapter.instance.getPlayerCount());
		for (i in 0...vector.length)
			vector[i] = 0;
		return vector;
	}

	inline private function __findID(str:String):Int {
		return @:privateAccess percents.__hashKey(str);
	}
}
