package backend.chart;

import backend.cache.BinCache;
import backend.cache.CacheEntry;
import backend.ChartMeta;
import backend.ChartMeta.SplitPart;

class ChartLoader
{
	public static var status:String = null;
	public static var progress:Float = -1;

	public static function isChart(file:String):Bool
	{
		final lower:String = file.toLowerCase();
		if (!StringTools.endsWith(lower, '.json')) return false;
		final base:String = haxe.io.Path.withoutExtension(lower);
		return !(base == 'events' || StringTools.endsWith(base, '-events') || StringTools.endsWith(base, '-metadata') || base == 'metadata');
	}

	public static function stampOf(path:String):String
	{
		var date:Float = 0;
		try date = sys.FileSystem.stat(path).mtime.getTime() catch (e:Dynamic) {}
		return backend.native.Native.fileSize(path) + ':' + date;
	}

	public static function read(path:String):JsonChart.ChartResult
	{
		status = 'reading chart';
		progress = 0;
		final report:Float->Void = p -> progress = p;
		final r = JsonChart.load(path, report);
		status = null;
		progress = -1;
		return r;
	}

	static function readLayered(paths:Array<String>):JsonChart.ChartResult
	{
		var meta:ChartMeta = null;
		var builder:NoteBuilder = null;
		final parts:Array<SplitPart> = [];
		var dropped:Float = 0;
		for (i in 0...paths.length) {
			final r = read(paths[i]);
			fourKeys(r.meta.keys, null);
			dropped += r.builder.dropped;
			if (r.meta.entries > 0) {
				final part:SplitPart = new SplitPart();
				part.speed = r.meta.speed;
				part.bpm = r.meta.bpm;
				part.startMs = r.meta.firstMs;
				part.endMs = r.meta.lastMs;
				parts.push(part);
			}
			if (builder == null) {
				meta = r.meta;
				builder = r.builder;
				continue;
			}
			for (l in 0...builder.laneCount) builder.lanes[l].takeFrom(r.builder.lanes[l]);
		}
		builder.dropped = dropped;
		builder.finish();
		meta.measure(builder);
		meta.parts = parts;
		meta.format = 'layered split (' + paths.length + ' charts)';
		return {meta: meta, builder: builder, events: [], song: null};
	}

	static function fourKeys(keys:Int, e:CacheEntry):CacheEntry
	{
		if (keys != 4) throw 'This chart has $keys keys. H-Slice only plays 4-key charts for now.';
		return e;
	}

	public static function stampOfAll(paths:Array<String>):String
		return paths.length == 1 ? stampOf(paths[0]) : [for (p in paths) haxe.io.Path.withoutDirectory(p) + '=' + stampOf(p)].join('|');

	public static function entryFor(cache:BinCache, key:String, paths:Array<String>, threads:Int):CacheEntry
	{
		final stamp:String = stampOfAll(paths);
		final hit:CacheEntry = cache.find(key, stamp);
		if (hit != null) return fourKeys(hit.keys, hit);
		final r = paths.length == 1 ? read(paths[0]) : readLayered(paths);
		fourKeys(r.meta.keys, null);
		status = 'making cache';
		final e:CacheEntry = cache.store(key, stamp, r.meta, r.builder, threads, r.events, r.song);
		status = null;
		return e;
	}
}
