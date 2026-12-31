package modchart.engine.modifiers.list;

import flixel.FlxG;
import flixel.math.FlxMath;
import haxe.ds.Vector;
import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;
import modchart.backend.core.VisualParameters;
import modchart.backend.util.ModchartUtil;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Stealth extends Modifier {
	static inline final MAX_CACHED_LANES:Int = 16;

	var stealthID:Int;
	var darkID:Int;
	var alphaID:Int;
	var suddenID:Int;
	var suddenStartID:Int;
	var suddenEndID:Int;
	var suddenGlowID:Int;
	var hiddenID:Int;
	var hiddenStartID:Int;
	var hiddenEndID:Int;
	var hiddenGlowID:Int;

	var stealthLaneIDs:Vector<Int>;
	var darkLaneIDs:Vector<Int>;
	var alphaLaneIDs:Vector<Int>;

	public function new(pf) {
		super(pf);

		setPercent('alpha', 1, -1);

		setPercent('suddenStart', 5, -1);
		setPercent('suddenEnd', 3, -1);
		setPercent('suddenGlow', 1, -1);

		setPercent('hiddenStart', 5, -1);
		setPercent('hiddenEnd', 3, -1);
		setPercent('hiddenGlow', 1, -1);

		stealthID = findID('stealth');
		darkID = findID('dark');
		alphaID = findID('alpha');
		suddenID = findID('sudden');
		suddenStartID = findID('suddenStart');
		suddenEndID = findID('suddenEnd');
		suddenGlowID = findID('suddenGlow');
		hiddenID = findID('hidden');
		hiddenStartID = findID('hiddenStart');
		hiddenEndID = findID('hiddenEnd');
		hiddenGlowID = findID('hiddenGlow');

		stealthLaneIDs = new Vector<Int>(MAX_CACHED_LANES);
		darkLaneIDs = new Vector<Int>(MAX_CACHED_LANES);
		alphaLaneIDs = new Vector<Int>(MAX_CACHED_LANES);
		for (l in 0...MAX_CACHED_LANES) {
			stealthLaneIDs[l] = findID('stealth$l');
			darkLaneIDs[l] = findID('dark$l');
			alphaLaneIDs[l] = findID('alpha$l');
		}
		_fmHasPos = false;
		_fmSkipShouldRun = true;
	}

	override public function isEnabled(player:Int):Bool {
		if (getUnsafe(alphaID, player) != 1 || getUnsafe(stealthID, player) != 0 || getUnsafe(darkID, player) != 0
			|| getUnsafe(suddenID, player) != 0 || getUnsafe(hiddenID, player) != 0)
			return true;
		for (l in 0...MAX_CACHED_LANES) {
			if (getUnsafe(stealthLaneIDs[l], player) != 0 || getUnsafe(darkLaneIDs[l], player) != 0 || getUnsafe(alphaLaneIDs[l], player) != 0)
				return true;
		}
		return false;
	}

	private inline function computeSudden(data:VisualParameters, params:ModifierParameters) {
		final player = params.player;
		final sudden = getUnsafe(suddenID, player);
		if (sudden == 0)
			return;

		final start = getUnsafe(suddenStartID, player) * 100;
		final end = getUnsafe(suddenEndID, player) * 100;
		final glow = getUnsafe(suddenGlowID, player);

		final alpha = FlxMath.remapToRange(FlxMath.bound(params.distance, end, start), end, start, 1, 0);

		if (glow != 0)
			data.glow += Math.max(0, (1 - alpha) * sudden * 2) * glow;
		data.alpha *= alpha * sudden;
	}

	private inline function computeHidden(data:VisualParameters, params:ModifierParameters) {
		final player = params.player;
		final hidden = getUnsafe(hiddenID, player);
		if (hidden == 0)
			return;

		final start = getUnsafe(hiddenStartID, player) * 100;
		final end = getUnsafe(hiddenEndID, player) * 100;
		final glow = getUnsafe(hiddenGlowID, player);

		final alpha = FlxMath.remapToRange(FlxMath.bound(params.distance, end, start), end, start, 0, 1);

		if (glow != 0)
			data.glow += Math.max(0, (1 - alpha) * hidden * 2) * glow;
		data.alpha *= alpha * hidden;
	}

	override public function visuals(data:VisualParameters, params:ModifierParameters) {
		final player = params.player;
		final lane = params.lane;
		final inCache = lane >= 0 && lane < MAX_CACHED_LANES;

		final visibility = if (params.isTapArrow)
			getUnsafe(stealthID, player) + (inCache ? getUnsafe(stealthLaneIDs[lane], player) : getPercent('stealth' + Std.string(lane), player))
		else
			getUnsafe(darkID, player) + (inCache ? getUnsafe(darkLaneIDs[lane], player) : getPercent('dark' + Std.string(lane), player));

		final alphaVal = getUnsafe(alphaID, player) + (inCache ? getUnsafe(alphaLaneIDs[lane], player) : getPercent('alpha' + Std.string(lane), player));
		data.alpha = alphaVal * (1 - ((Math.max(0.5, visibility) - 0.5) * 2));
		data.glow += visibility * 2;

		// sudden & hidden
		if (params.isTapArrow) {
			computeSudden(data, params);
			computeHidden(data, params);
		}

		return data;
	}

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
