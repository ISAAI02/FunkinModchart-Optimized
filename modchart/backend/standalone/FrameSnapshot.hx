package modchart.backend.standalone;

import flixel.FlxSprite;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
final class FrameSnapshot {
	public var songPosition:Float = 0;
	public var curBeat:Float = 0;
	public var crochet:Float = 0;
	public var scrollSpeed:Float = 0;
	public var keyCount:Int = 4;
	public var playerCount:Int = 2;
	public var downscroll:Bool = false;

	public var recX:Array<Array<Float>> = [];
	public var recY:Array<Array<Float>> = [];

	// Flat per-player sprite buckets (reused via resize(0), zero per-frame allocations)
	public var receptors:Array<Array<FlxSprite>> = [];
	public var receptorLane:Array<Array<Int>> = [];
	public var receptorTime:Array<Array<Float>> = [];

	public var arrows:Array<Array<FlxSprite>> = [];
	public var arrowLane:Array<Array<Int>> = [];
	public var arrowTime:Array<Array<Float>> = [];

	public var holds:Array<Array<FlxSprite>> = [];
	public var holdLane:Array<Array<Int>> = [];
	public var holdTime:Array<Array<Float>> = [];
	public var holdParentTime:Array<Array<Float>> = [];
	public var holdLen:Array<Array<Float>> = [];
	public var holdIsEnd:Array<Array<Bool>> = [];
	public var holdHit:Array<Array<Bool>> = [];
	public var holdSubdivs:Array<Array<Int>> = [];

	public var attachments:Array<Array<FlxSprite>> = [];
	public var attachLane:Array<Array<Int>> = [];
	public var attachTime:Array<Array<Float>> = [];

	public function new() {
		ensurePlayer(0);
		ensurePlayer(1);
	}

	public function reset():Void {
		final pLen = receptors.length;
		for (p in 0...pLen) {
			final rx = recX[p];
			final ry = recY[p];
			for (l in 0...rx.length) {
				rx[l] = 0;
				ry[l] = 0;
			}

			receptors[p].resize(0);
			receptorLane[p].resize(0);
			receptorTime[p].resize(0);

			arrows[p].resize(0);
			arrowLane[p].resize(0);
			arrowTime[p].resize(0);

			holds[p].resize(0);
			holdLane[p].resize(0);
			holdTime[p].resize(0);
			holdParentTime[p].resize(0);
			holdLen[p].resize(0);
			holdIsEnd[p].resize(0);
			holdHit[p].resize(0);
			holdSubdivs[p].resize(0);

			attachments[p].resize(0);
			attachLane[p].resize(0);
			attachTime[p].resize(0);
		}
	}

	public inline function ensurePlayer(p:Int):Void {
		while (receptors.length <= p) {
			recX.push([0.0, 0.0, 0.0, 0.0]);
			recY.push([0.0, 0.0, 0.0, 0.0]);

			receptors.push([]);
			receptorLane.push([]);
			receptorTime.push([]);

			arrows.push([]);
			arrowLane.push([]);
			arrowTime.push([]);

			holds.push([]);
			holdLane.push([]);
			holdTime.push([]);
			holdParentTime.push([]);
			holdLen.push([]);
			holdIsEnd.push([]);
			holdHit.push([]);
			holdSubdivs.push([]);

			attachments.push([]);
			attachLane.push([]);
			attachTime.push([]);
		}
	}

	public inline function setReceptorDefault(player:Int, lane:Int, x:Float, y:Float):Void {
		final rx = recX[player];
		final ry = recY[player];
		if (lane >= rx.length) {
			final oldLen = rx.length;
			rx.resize(lane + 1);
			ry.resize(lane + 1);
			for (i in oldLen...lane) {
				rx[i] = 0;
				ry[i] = 0;
			}
		}
		rx[lane] = x;
		ry[lane] = y;
	}

	public inline function getRecX(lane:Int, player:Int):Float {
		final rx = (player >= 0 && player < recX.length) ? recX[player] : null;
		return (rx != null && lane >= 0 && lane < rx.length) ? rx[lane] : 0;
	}

	public inline function getRecY(lane:Int, player:Int):Float {
		final ry = (player >= 0 && player < recY.length) ? recY[player] : null;
		return (ry != null && lane >= 0 && lane < ry.length) ? ry[lane] : 0;
	}
}
