package modchart.engine.modifiers.list;

import flixel.FlxG;
import flixel.math.FlxMath;
import haxe.ds.Vector;
import modchart.Manager;
import modchart.backend.core.ArrowData;
import modchart.backend.core.ModifierParameters;
import modchart.backend.util.ModchartUtil;

// Default modifier
// Handles scroll speed, scroll angle and reverse modifiers
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
class Reverse extends Modifier {
	static inline final MAX_CACHED_LANES:Int = 16;

	var splitID:Int;
	var altID:Int;
	var crossID:Int;
	var revID:Int;
	var unboundedID:Int;
	var centeredID:Int;
	var xmodID:Int;
	var scrollAngleXID:Int;
	var scrollAngleYID:Int;
	var scrollAngleZID:Int;
	var curvedPeriodID:Int;
	var curvedXID:Int;
	var curvedYID:Int;
	var curvedZID:Int;

	var revLaneIDs:Vector<Int>;
	var xmodLaneIDs:Vector<Int>;
	var _scrollVec:Vector3 = new Vector3();

	public function new(pf) {
		super(pf);

		setPercent('xmod', 1, -1);

		splitID = findID('split');
		altID = findID('alternate');
		crossID = findID('cross');
		revID = findID('reverse');
		unboundedID = findID('unboundedReverse');
		centeredID = findID('centered');
		xmodID = findID('xmod');
		scrollAngleXID = findID('scrollAngleX');
		scrollAngleYID = findID('scrollAngleY');
		scrollAngleZID = findID('scrollAngleZ');
		curvedPeriodID = findID('curvedScrollPeriod');
		curvedXID = findID('curvedScrollX');
		curvedYID = findID('curvedScrollY');
		curvedZID = findID('curvedScrollZ');

		revLaneIDs = new Vector<Int>(MAX_CACHED_LANES);
		xmodLaneIDs = new Vector<Int>(MAX_CACHED_LANES);
		for (l in 0...MAX_CACHED_LANES) {
			revLaneIDs[l] = findID('reverse$l');
			xmodLaneIDs[l] = findID('xmod$l');
		}
		_fmHasVis = false;
		_fmSkipShouldRun = true;
	}

	public function getReverseValue(dir:Int, player:Int) {
		final kNum = @:privateAccess pf.modifiers._frameActive ? pf.modifiers._frameKeyCount : getKeyCount();
		var val:Float = 0;
		if (dir >= (kNum >> 1))
			val = val + getUnsafe(splitID, player);

		if ((dir % 2) == 1)
			val = val + getUnsafe(altID, player);

		var first = kNum * 0.25;
		var last = kNum - 1 - first;

		if (dir >= first && dir <= last)
			val = val + getUnsafe(crossID, player);

		final revLane = (dir >= 0 && dir < MAX_CACHED_LANES) ? getUnsafe(revLaneIDs[dir], player) : getPercent('reverse' + Std.string(dir), player);
		val = val + getUnsafe(revID, player) + revLane;

		if (getUnsafe(unboundedID, player) == 0) {
			val %= 2;
			if (val > 1)
				val = 2 - val;
		}

		// downscroll
		if (@:privateAccess pf.modifiers._frameActive ? pf.modifiers._frameDownScroll : Adapter.instance.getDownscroll())
			val = 1 - val;
		return val;
	}

	override public function render(curPos:Vector3, params:ModifierParameters) {
		var player = params.player;
		var initialY = Adapter.instance.getDefaultReceptorY(params.lane, player) + ARROW_SIZEDIV2;
		var reversePerc = getReverseValue(params.lane, player);
		var shift = FlxMath.lerp(initialY, HEIGHT - initialY, reversePerc);

		var centerPercent = getUnsafe(centeredID, player);
		if (centerPercent != 0)
			shift = FlxMath.lerp(shift, (HEIGHT * 0.5) - ARROW_SIZEDIV2, centerPercent);

		final scrollSpeed = @:privateAccess pf.modifiers._frameActive ? pf.modifiers._frameScrollSpeed : Adapter.instance.getCurrentScrollSpeed();
		var distance = params.distance * scrollSpeed;

		_scrollVec.setTo(0, FlxMath.lerp(distance, -distance, reversePerc), 0);
		applyScrollMods(_scrollVec, params);

		curPos.x = curPos.x + _scrollVec.x;
		curPos.y = shift + _scrollVec.y;
		curPos.z = curPos.z + _scrollVec.z;

		return curPos;
	}

	function applyScrollMods(scroll:Vector3, params:ModifierParameters) {
		final player = params.player;
		final lane = params.lane;

		// Speed
		final laneXmod = (lane >= 0 && lane < MAX_CACHED_LANES) ? getUnsafe(xmodLaneIDs[lane], player) : getPercent('xmod' + Std.string(lane), player);
		scroll.y = scroll.y * (getUnsafe(xmodID, player) + laneXmod);

		// Main
		var angleX = getUnsafe(scrollAngleXID, player);
		var angleY = getUnsafe(scrollAngleYID, player);
		var angleZ = getUnsafe(scrollAngleZID, player);

		// Curved
		final cx = getUnsafe(curvedXID, player);
		final cy = getUnsafe(curvedYID, player);
		final cz = getUnsafe(curvedZID, player);
		if (cx != 0 || cy != 0 || cz != 0) {
			final shift:Float = params.distance * 0.25 * (1 + getUnsafe(curvedPeriodID, player));
			angleX += shift * cx;
			angleY += shift * cy;
			angleZ += shift * cz;
		}

		// angleY doesnt do anything if angleX and angleZ are disabled
		if (angleX == 0 && angleZ == 0)
			return scroll;

		// Fast-paths for single-axis scroll rotation of (0, scroll.y, 0)
		final sy = scroll.y;
		if (angleY == 0 && angleZ == 0) {
			final rad = angleX * (Math.PI / 180.0);
			scroll.y = sy * cos(rad);
			scroll.z = sy * sin(rad);
			return scroll;
		}
		if (angleX == 0 && angleY == 0) {
			final rad = angleZ * (Math.PI / 180.0);
			scroll.x = -sy * sin(rad);
			scroll.y = sy * cos(rad);
			return scroll;
		}

		return ModchartUtil.rotate3DVectorInto(scroll, angleX, angleY, angleZ, scroll);
	}

	override public function shouldRun(params:ModifierParameters):Bool
		return true;
}
