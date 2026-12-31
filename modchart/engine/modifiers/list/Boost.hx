package modchart.engine.modifiers.list;

import flixel.math.FlxMath;
import flixel.tweens.FlxEase;
import haxe.ds.Vector;
import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;
import modchart.backend.util.ModchartUtil;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Boost extends Modifier {
	static inline final MAX_CACHED_LANES:Int = 16;

	var boostID:Int;
	var brakeID:Int;
	var waveID:Int;
	var boostLaneIDs:Vector<Int>;
	var brakeLaneIDs:Vector<Int>;
	var waveLaneIDs:Vector<Int>;

	public function new(pf) {
		super(pf);

		setPercent('waveMult', 1, -1);

		boostID = findID('boost');
		brakeID = findID('brake');
		waveID = findID('wave');
		boostLaneIDs = new Vector<Int>(MAX_CACHED_LANES);
		brakeLaneIDs = new Vector<Int>(MAX_CACHED_LANES);
		waveLaneIDs = new Vector<Int>(MAX_CACHED_LANES);
		for (l in 0...MAX_CACHED_LANES) {
			boostLaneIDs[l] = findID('boost$l');
			brakeLaneIDs[l] = findID('brake$l');
			waveLaneIDs[l] = findID('wave$l');
		}
		_fmHasVis = false;
		_fmSkipShouldRun = true;
	}

	override public function isEnabled(player:Int):Bool {
		if (getUnsafe(boostID, player) != 0 || getUnsafe(brakeID, player) != 0 || getUnsafe(waveID, player) != 0)
			return true;
		for (l in 0...MAX_CACHED_LANES) {
			if (getUnsafe(boostLaneIDs[l], player) != 0 || getUnsafe(brakeLaneIDs[l], player) != 0 || getUnsafe(waveLaneIDs[l], player) != 0)
				return true;
		}
		return false;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		final player = params.player;
		final lane = params.lane;
		final inCache = lane >= 0 && lane < MAX_CACHED_LANES;
		final fYOffset = params.distance;

		final boost = getUnsafe(boostID, player) + (inCache ? getUnsafe(boostLaneIDs[lane], player) : 0);
		if (boost != 0) {
			final fEffectHeight = HEIGHT;
			final fNewYOffset = fYOffset * 1.5 / ((fYOffset + fEffectHeight / 1.2) / fEffectHeight);
			var fAccelYAdjust = .75 * boost * (fNewYOffset - fYOffset);
			fAccelYAdjust = ModchartUtil.clamp(fAccelYAdjust, -400, 400);
			curPos.y += fAccelYAdjust;
		}

		final brake = getUnsafe(brakeID, player) + (inCache ? getUnsafe(brakeLaneIDs[lane], player) : 0);
		if (brake != 0) {
			final fEffectHeight = HEIGHT;
			final fScale = FlxMath.remapToRange(fYOffset, 0., fEffectHeight, 0, 1.);
			final fNewYOffset = fYOffset * fScale;
			var fBrakeYAdjust = .75 * brake * (fNewYOffset - fYOffset);
			fBrakeYAdjust = ModchartUtil.clamp(fBrakeYAdjust, -400., 400.);
			curPos.y += fBrakeYAdjust;
		}

		final wave = getUnsafe(waveID, player) + (inCache ? getUnsafe(waveLaneIDs[lane], player) : 0);
		if (wave != 0) {
			curPos.y += wave * 20.0 * sin(fYOffset / 96.);
		}

		return curPos;
	}

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
