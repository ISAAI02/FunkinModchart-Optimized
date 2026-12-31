package modchart.engine.events;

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
	// Dynamic per-(modID, player) sorted event lists (no StringMap, no 256-event cap)
	private var tableByID:Array<Array<Array<Event>>> = [];
	private var eventList:Vector<Event> = new Vector<Event>(256);
	private var eventCount:Int = 0;
	private var firstActiveIndex:Int = 0;
	private var lastBeat:Float = -999999;

	private var pf:PlayField;

	public function new(pf:PlayField) {
		this.pf = pf;
	}

	public function add(event:Event) {
		if (event.modID < 0 && event.name != null)
			event.modID = @:privateAccess pf.modifiers.__findID(event.name);

		final id = event.modID;
		final player = event.player;
		if (id >= 0 && player >= 0) {
			if (id >= tableByID.length)
				tableByID.resize(id + 1);
			var entry = tableByID[id];
			if (entry == null) {
				entry = [];
				tableByID[id] = entry;
			}
			if (player >= entry.length)
				entry.resize(player + 1);
			var list = entry[player];
			if (list == null) {
				list = [];
				entry[player] = list;
			}

			// Insert sorted by beat and maintain exact prev linkage even on out-of-order inserts
			var pos = list.length;
			list.push(event);
			while (pos > 0 && cmpBeat(event, list[pos - 1]) < 0) {
				list[pos] = list[pos - 1];
				pos--;
			}
			list[pos] = event;
			event.prev = pos > 0 ? list[pos - 1] : null;
			if (pos + 1 < list.length)
				list[pos + 1].prev = event;
		}

		insertEventSorted(event);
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

	private function insertEventSorted(event:Event) {
		final len = eventCount;
		if (len >= eventList.length) {
			final newCap = eventList.length + (eventList.length >> 1);
			final newVec = new Vector<Event>(newCap > len ? newCap : len + 64);
			Vector.blit(eventList, 0, newVec, 0, eventList.length);
			eventList = newVec;
		}

		var pos = len;
		while (pos > 0 && cmpBeat(event, eventList[pos - 1]) < 0) {
			eventList[pos] = eventList[pos - 1];
			pos--;
		}
		eventList[pos] = event;
	}

	private inline function cmpBeat(a:Event, b:Event):Int {
		return a.beat < b.beat ? -1 : (a.beat > b.beat ? 1 : 0);
	}
}
