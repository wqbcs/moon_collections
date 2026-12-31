///|
pub fn[K : Compare, V] to_sorted_map(
  im : @indexmap.IndexMap[K, V],
) -> @sortedmap.SortedMap[K, V] {
  let arr = im.to_array()
  arr.sort_by(fn(a : (K, V), b : (K, V)) -> Int32 { a.0.compare(b.0) })
  @sortedmap.SortedMap::from_sorted_entries(arr)
}

///|
pub fn[K : Hash + Eq, V] to_index_map(
  sm : @sortedmap.SortedMap[K, V],
) -> @indexmap.IndexMap[K, V] {
  let im = @indexmap.IndexMap::new()
  sm.each(fn(k : K, v : V) -> Unit { ignore(im.insert(k, v)) })
  im
}

///|
pub fn[K : Compare] to_sorted_set(
  iset : @indexmap.IndexSet[K],
) -> @sortedset.SortedSet[K] {
  @sortedset.SortedSet::from_array(iset.to_array())
}

///|
pub fn[K : Hash + Eq] to_index_set(
  ss : @sortedset.SortedSet[K],
) -> @indexmap.IndexSet[K] {
  let s = @indexmap.IndexSet::new()
  ss.each(fn(k : K) -> Unit { s.insert(k) })
  s
}
