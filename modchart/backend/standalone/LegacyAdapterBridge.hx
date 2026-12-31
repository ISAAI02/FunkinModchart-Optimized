package modchart.backend.standalone;

import flixel.FlxCamera;
import flixel.FlxSprite;

/**
 * Compatibility bridge that wraps any legacy `IAdapter` implementation into an `IFastAdapter`.
 * Each sprite's metadata is queried once per frame into flat parallel arrays inside `FrameSnapshot`,
 * so renderers never issue repeated virtual calls per hold segment or path step.
 */
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
final class LegacyAdapterBridge implements IFastAdapter {
	public final inner:IAdapter;

	public function new(inner:IAdapter) {
		this.inner = inner;
	}

	public function fillFrame(snapshot:FrameSnapshot):Void {
		fillFromAdapter(inner, snapshot);
	}

	public static function fillFromAdapter(adapter:IAdapter, snapshot:FrameSnapshot):Void {
		fillFromItems(adapter, adapter.getArrowItems(), snapshot);
	}

	public static function fillFromItems(adapter:IAdapter, items:Array<Array<Array<FlxSprite>>>, snapshot:FrameSnapshot):Void {
		snapshot.reset();
		snapshot.songPosition = adapter.getSongPosition();
		snapshot.curBeat = adapter.getCurrentBeat();
		snapshot.crochet = adapter.getCurrentCrochet();
		snapshot.scrollSpeed = adapter.getCurrentScrollSpeed();
		snapshot.keyCount = adapter.getKeyCount();
		snapshot.playerCount = adapter.getPlayerCount();
		snapshot.downscroll = adapter.getDownscroll();

		if (items == null)
			return;

		final pLen = items.length;
		for (p in 0...pLen) {
			final curItems = items[p];
			if (curItems == null || curItems.length == 0)
				continue;

			snapshot.ensurePlayer(p);

			final recs = curItems[0];
			if (recs != null) {
				final rList = snapshot.receptors[p];
				final rLane = snapshot.receptorLane[p];
				final rTime = snapshot.receptorTime[p];
				for (r in 0...recs.length) {
					final rec = recs[r];
					if (rec == null)
						continue;
					final lane = adapter.getLaneFromArrow(rec);
					final rx = adapter.getDefaultReceptorX(lane, p);
					final ry = adapter.getDefaultReceptorY(lane, p);
					snapshot.setReceptorDefault(p, lane, rx, ry);
					rList.push(rec);
					rLane.push(lane);
					rTime.push(adapter.getTimeFromArrow(rec));
				}
			}

			final arrs = curItems[1];
			if (arrs != null) {
				final aList = snapshot.arrows[p];
				final aLane = snapshot.arrowLane[p];
				final aTime = snapshot.arrowTime[p];
				for (a in 0...arrs.length) {
					final arr = arrs[a];
					if (arr == null)
						continue;
					aList.push(arr);
					aLane.push(adapter.getLaneFromArrow(arr));
					aTime.push(adapter.getTimeFromArrow(arr));
				}
			}

			final hlds = curItems[2];
			if (hlds != null) {
				final hList = snapshot.holds[p];
				final hLane = snapshot.holdLane[p];
				final hTime = snapshot.holdTime[p];
				final hParent = snapshot.holdParentTime[p];
				final hLen = snapshot.holdLen[p];
				final hEnd = snapshot.holdIsEnd[p];
				final hHit = snapshot.holdHit[p];
				final hSub = snapshot.holdSubdivs[p];
				for (h in 0...hlds.length) {
					final hold = hlds[h];
					if (hold == null)
						continue;
					hList.push(hold);
					hLane.push(adapter.getLaneFromArrow(hold));
					hTime.push(adapter.getTimeFromArrow(hold));
					hParent.push(adapter.getHoldParentTime(hold));
					hLen.push(adapter.getHoldLength(hold));
					hEnd.push(adapter.isHoldEnd(hold));
					hHit.push(adapter.arrowHit(hold));
					hSub.push(adapter.getHoldSubdivisions(hold));
				}
			}

			final atts = curItems[3];
			if (atts != null) {
				final sList = snapshot.attachments[p];
				final sLane = snapshot.attachLane[p];
				final sTime = snapshot.attachTime[p];
				for (s in 0...atts.length) {
					final att = atts[s];
					if (att == null)
						continue;
					sList.push(att);
					sLane.push(adapter.getLaneFromArrow(att));
					sTime.push(adapter.getTimeFromArrow(att));
				}
			}
		}
	}

	// Forwarded legacy IAdapter methods
	public function onModchartingInitialization():Void inner.onModchartingInitialization();
	public function onModchartingDispose():Void inner.onModchartingDispose();
	public function getSongPosition():Float return inner.getSongPosition();
	public function getCurrentBeat():Float return inner.getCurrentBeat();
	public function getCurrentCrochet():Float return inner.getCurrentCrochet();
	public function getCurrentScrollSpeed():Float return inner.getCurrentScrollSpeed();
	public function getBeatFromStep(step:Float):Float return inner.getBeatFromStep(step);
	public function getDefaultReceptorX(lane:Int, player:Int):Float return inner.getDefaultReceptorX(lane, player);
	public function getDefaultReceptorY(lane:Int, player:Int):Float return inner.getDefaultReceptorY(lane, player);
	public function getTimeFromArrow(arrow:FlxSprite):Float return inner.getTimeFromArrow(arrow);
	public function isTapNote(sprite:FlxSprite):Bool return inner.isTapNote(sprite);
	public function isHoldEnd(sprite:FlxSprite):Bool return inner.isHoldEnd(sprite);
	public function arrowHit(sprite:FlxSprite):Bool return inner.arrowHit(sprite);
	public function getHoldParentTime(sprite:FlxSprite):Float return inner.getHoldParentTime(sprite);
	public function getHoldLength(sprite:FlxSprite):Float return inner.getHoldLength(sprite);
	public function getLaneFromArrow(sprite:FlxSprite):Int return inner.getLaneFromArrow(sprite);
	public function getPlayerFromArrow(sprite:FlxSprite):Int return inner.getPlayerFromArrow(sprite);
	public function getKeyCount(?player:Int):Int return inner.getKeyCount(player);
	public function getPlayerCount():Int return inner.getPlayerCount();
	public function getArrowCamera():Array<FlxCamera> return inner.getArrowCamera();
	public function getHoldSubdivisions(item:FlxSprite):Int return inner.getHoldSubdivisions(item);
	public function getDownscroll():Bool return inner.getDownscroll();
	public function getArrowItems():Array<Array<Array<FlxSprite>>> return inner.getArrowItems();
}
