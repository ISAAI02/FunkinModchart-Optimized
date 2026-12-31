package modchart.engine.events;

import haxe.ds.StringMap;
import haxe.ds.Vector;
import modchart.backend.util.ModchartUtil;
import modchart.engine.PlayField;
import modchart.events.types.*;

#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:allow(modchart.engine.events.Event)
class EventManager {
	private var table:StringMap<Array<Vector<Event>>> = new StringMap();
	private var tableCounts:StringMap<Array<Int>> = new StringMap();
	private var eventList:Vector<Event> = new Vector<Event>(256);
	private var eventCount:Int = 0;
	private var firstActiveIndex:Int = 0;
	private var lastBeat:Float = -999999;

	private var pf:PlayField;

	public function new(pf:PlayField) {
		this.pf = pf;
	}

	public function add(event:Event) {
		if (event.name != null) {
			final lwr = event.name.toLowerCase();
			var player = event.player;

			var entry = table.get(lwr);
			var counts = tableCounts.get(lwr);
			if (entry == null) {
				entry = [];
				counts = [];
				table.set(lwr, entry);
				tableCounts.set(lwr, counts);
			}
			if (entry[player] == null) {
				entry[player] = new Vector<Event>(256);
				counts[player] = 0;
				event.prev = null;
			} else {
				final len = counts[player];
				if (len > 0)
					event.prev = entry[player][len - 1];
			}
			insertSortedAt(entry[player], counts[player], event, false);
			if (counts[player] < entry[player].length)
				counts[player]++;
		}

		insertSortedAt(eventList, eventCount, event, true);
		if (event.beat <= lastBeat)
			firstActiveIndex = 0;
		eventCount++;
	}

	public function update(curBeat:Float) {
		if (curBeat < lastBeat)
			firstActiveIndex = 0;
		lastBeat = curBeat;

		var i = firstActiveIndex;
		while (i < eventCount) {
			var ev = eventList[i];
			if (ev.beat >= curBeat) {
				for (j in i...eventCount) {
					final future = eventList[j];
					if (!future.active)
						break;
					future.active = false;
				}
				break;
			}
			ev.active = true;
			ev.update(curBeat);
			if (i == firstActiveIndex && ev.fired)
				firstActiveIndex++;
			i++;
		}
	}

	public function getLastEventBefore(event:Event):Event {
		return event.prev;
	}

	private function insertSortedAt(vec:Vector<Event>, len:Int, event:Event, resize:Bool = false) {
		if (len >= vec.length) {
			if (!resize)
				return;
			var newVec = new Vector<Event>(vec.length + 64);

			Vector.blit(vec, 0, newVec, 0, vec.length);
			vec = newVec;
			// only applies to main list
			eventList = vec;
		}

		// insert already sorted
		var pos = len;
		while (pos > 0 && cmpBeat(event, vec[pos - 1]) < 0) {
			vec[pos] = vec[pos - 1];
			pos--;
		}
		vec[pos] = event;
	}

	private inline function cmpBeat(a:Event, b:Event):Int {
		return a.beat < b.beat ? -1 : (a.beat > b.beat ? 1 : 0);
	}
}
