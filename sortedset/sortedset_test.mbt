///|
test "sortedset_keys_array" {
  let s = @sortedset.SortedSet::from_array([3, 1, 2])
  assert_true(s.keys_array() == [1, 2, 3])
}

///|
test "sortedset_debug_repr" {
  let s = @sortedset.SortedSet::from_array([1, 2])
  assert_true(repr(s).length() > 0)
}

///|
test "sortedset_new_is_empty" {
  let s : @sortedset.SortedSet[Int32] = @sortedset.SortedSet::new()
  assert_true(s.is_empty())
  assert_true(s.len() == 0)
  assert_true(s.first() == None)
  assert_true(s.last() == None)
}

///|
test "sortedset_insert_and_duplicate" {
  let s = @sortedset.SortedSet::new()
  assert_true(s.insert(3) == true)
  assert_true(s.insert(1) == true)
  assert_true(s.insert(3) == false)
  assert_true(s.len() == 2)
  assert_true(s.to_array() == [1, 3])
}

///|
test "sortedset_from_array_sorts_and_dedupes" {
  let s = @sortedset.SortedSet::from_array([5, 3, 5, 1, 9, 3])
  assert_true(s.to_array() == [1, 3, 5, 9])
  assert_true(s.len() == 4)
}

///|
test "sortedset_from_sorted_array" {
  let s = @sortedset.SortedSet::from_sorted_array([1, 2, 3])
  assert_true(s.to_array() == [1, 2, 3])
  assert_true(s.contains(2))
}

///|
test "sortedset_from_sorted_array_repairs_invalid_input" {
  let unsorted = @sortedset.SortedSet::from_sorted_array([3, 1, 2])
  assert_true(unsorted.to_array() == [1, 2, 3])
  let duplicated = @sortedset.SortedSet::from_sorted_array([1, 1, 2])
  assert_true(duplicated.to_array() == [1, 2])
  assert_true(duplicated.len() == 2)
}

///|
test "sortedset_clone_is_independent" {
  let s = @sortedset.SortedSet::from_array([1, 2, 3])
  let c = s.clone()
  ignore(c.insert(4))
  ignore(c.remove(1))
  assert_true(s.to_array() == [1, 2, 3])
  assert_true(c.to_array() == [2, 3, 4])
  assert_true(s.fingerprint() != c.fingerprint())
}

///|
test "sortedset_remove" {
  let s = @sortedset.SortedSet::from_array([1, 2, 3])
  assert_true(s.remove(2))
  assert_true(!s.remove(2))
  assert_true(s.to_array() == [1, 3])
  assert_true(s.len() == 2)
}

///|
test "sortedset_first_last" {
  let s = @sortedset.SortedSet::from_array([10, 20, 30])
  assert_true(s.first() == Some(10))
  assert_true(s.last() == Some(30))
}

///|
test "sortedset_pop_first_last" {
  let s = @sortedset.SortedSet::from_array([1, 2, 3])
  assert_true(s.pop_first() == Some(1))
  assert_true(s.pop_last() == Some(3))
  assert_true(s.to_array() == [2])
  assert_true(s.pop_first() == Some(2))
  assert_true(s.pop_first() == None)
  assert_true(s.pop_last() == None)
}

///|
test "sortedset_floor_ceil" {
  let s = @sortedset.SortedSet::from_array([10, 20, 30])
  assert_true(s.floor(5) == None)
  assert_true(s.floor(10) == Some(10))
  assert_true(s.floor(25) == Some(20))
  assert_true(s.floor(30) == Some(30))
  assert_true(s.floor(99) == Some(30))
  assert_true(s.ceil(5) == Some(10))
  assert_true(s.ceil(10) == Some(10))
  assert_true(s.ceil(25) == Some(30))
  assert_true(s.ceil(30) == Some(30))
  assert_true(s.ceil(99) == None)
  let empty : @sortedset.SortedSet[Int32] = @sortedset.SortedSet::new()
  assert_true(empty.floor(1) == None)
  assert_true(empty.ceil(1) == None)
}

///|
test "sortedset_range" {
  let s = @sortedset.SortedSet::from_array([1, 3, 5, 7, 9])
  assert_true(s.range(3, 7) == [3, 5, 7])
  assert_true(s.range(4, 6) == [5])
  assert_true(s.range(0, 10) == [1, 3, 5, 7, 9])
  assert_true(s.range(7, 3) == [])
  assert_true(s.range(20, 30) == [])
  let empty : @sortedset.SortedSet[Int32] = @sortedset.SortedSet::new()
  assert_true(empty.range(0, 10) == [])
}

///|
test "sortedset_index_access" {
  let s = @sortedset.SortedSet::from_array([10, 20, 30])
  assert_true(s.get_index(0) == Some(10))
  assert_true(s.get_index(2) == Some(30))
  assert_true(s.get_index(3) == None)
  assert_true(s.get_index(-1) == None)
  assert_true(s.get_index_of(20) == Some(1))
  assert_true(s.get_index_of(25) == None)
}

///|
test "sortedset_iterators" {
  let s = @sortedset.SortedSet::from_array([3, 1, 2])
  assert_true(s.iter().to_array() == [1, 2, 3])
  assert_true(s.rev_iter().to_array() == [3, 2, 1])
  let mut sum = 0
  s.each(fn(k : Int32) -> Unit { sum = sum + k })
  assert_true(sum == 6)
}

///|
test "sortedset_union" {
  let a = @sortedset.SortedSet::from_array([1, 3, 5])
  let b = @sortedset.SortedSet::from_array([2, 3, 6])
  assert_true(a.union(b).to_array() == [1, 2, 3, 5, 6])
  let empty : @sortedset.SortedSet[Int32] = @sortedset.SortedSet::new()
  assert_true(a.union(empty).to_array() == [1, 3, 5])
  assert_true(empty.union(a).to_array() == [1, 3, 5])
}

///|
test "sortedset_intersect" {
  let a = @sortedset.SortedSet::from_array([1, 3, 5])
  let b = @sortedset.SortedSet::from_array([2, 3, 6])
  assert_true(a.intersect(b).to_array() == [3])
  let c = @sortedset.SortedSet::from_array([7, 8])
  assert_true(a.intersect(c).is_empty())
}

///|
test "sortedset_difference" {
  let a = @sortedset.SortedSet::from_array([1, 2, 3, 4])
  let b = @sortedset.SortedSet::from_array([2, 4, 5])
  assert_true(a.difference(b).to_array() == [1, 3])
  assert_true(b.difference(a).to_array() == [5])
}

///|
test "sortedset_symmetric_difference" {
  let a = @sortedset.SortedSet::from_array([1, 2, 3])
  let b = @sortedset.SortedSet::from_array([3, 4, 5])
  assert_true(a.symmetric_difference(b).to_array() == [1, 2, 4, 5])
}

///|
test "sortedset_relations" {
  let small = @sortedset.SortedSet::from_array([2, 3])
  let big = @sortedset.SortedSet::from_array([1, 2, 3, 4])
  let other = @sortedset.SortedSet::from_array([5, 6])
  assert_true(small.is_subset(big))
  assert_true(!big.is_subset(small))
  assert_true(big.is_superset(small))
  assert_true(small.is_disjoint(other))
  assert_true(!small.is_disjoint(big))
  let empty : @sortedset.SortedSet[Int32] = @sortedset.SortedSet::new()
  assert_true(empty.is_subset(small))
  assert_true(empty.is_disjoint(small))
}

///|
test "sortedset_retain_filter" {
  let s = @sortedset.SortedSet::from_array([1, 2, 3, 4, 5])
  s.retain(fn(k : Int32) -> Bool { k % 2 == 0 })
  assert_true(s.to_array() == [2, 4])
  let f = s.filter(fn(k : Int32) -> Bool { k > 2 })
  assert_true(f.to_array() == [4])
  assert_true(s.to_array() == [2, 4])
}

///|
test "sortedset_fingerprint_insertion_order_free" {
  let a = @sortedset.SortedSet::from_array([3, 1, 2])
  let b = @sortedset.SortedSet::from_array([1, 2, 3])
  let c = @sortedset.SortedSet::new()
  ignore(c.insert(2))
  ignore(c.insert(3))
  ignore(c.insert(1))
  assert_true(a.fingerprint() == b.fingerprint())
  assert_true(a.fingerprint() == c.fingerprint())
  assert_true(a.ordered_eq(b))
  assert_true(a.ordered_eq(c))
}

///|
test "sortedset_fingerprint_cache_invalidation" {
  let s = @sortedset.SortedSet::from_array([1, 2, 3])
  let before = s.fingerprint()
  assert_true(s.fingerprint() == before)
  ignore(s.insert(4))
  assert_true(s.fingerprint() != before)
  let after_insert = s.fingerprint()
  ignore(s.remove(4))
  assert_true(s.fingerprint() == before)
  assert_true(after_insert != before)
}

///|
test "sortedset_ordered_eq_content" {
  let a = @sortedset.SortedSet::from_array([1, 2, 3])
  let b = @sortedset.SortedSet::from_array([1, 2, 4])
  assert_true(!a.ordered_eq(b))
  assert_true(!a.ordered_eq(@sortedset.SortedSet::from_array([1, 2])))
}

///|
fn[T : @traits.Collection] ss_collection_len(c : T) -> Int32 {
  c.len()
}

///|
test "sortedset_collection_trait" {
  let s = @sortedset.SortedSet::from_array([1, 2, 3])
  assert_true(ss_collection_len(s) == 3)
}

///|
test "sortedset_clear" {
  let s = @sortedset.SortedSet::from_array([1, 2, 3])
  s.clear()
  assert_true(s.is_empty())
  assert_true(s.to_array() == [])
}

///|
test "sortedset_large_scale" {
  let s : @sortedset.SortedSet[Int32] = @sortedset.SortedSet::new()
  let mut i = 0
  while i < 1000 {
    ignore(s.insert(i * 2))
    i = i + 1
  }
  assert_true(s.len() == 1000)
  assert_true(s.first() == Some(0))
  assert_true(s.last() == Some(1998))
  assert_true(s.contains(1000))
  assert_true(!s.contains(1001))
  assert_true(s.get_index_of(1000) == Some(500))
  let arr = s.to_array()
  let mut ok = true
  let mut j = 0
  while j + 1 < arr.length() {
    if arr[j] >= arr[j + 1] {
      ok = false
    }
    j = j + 1
  }
  assert_true(ok)
}

///|
test "sortedset_symmetric_difference_self_remainder" {
  let a = @sortedset.SortedSet::from_array([4, 5])
  let b = @sortedset.SortedSet::from_array([1, 2, 3])
  assert_true(a.symmetric_difference(b).to_array() == [1, 2, 3, 4, 5])
}

///|
test "sortedset_subset_missing_smaller" {
  let self = @sortedset.SortedSet::from_array([1, 4])
  let other = @sortedset.SortedSet::from_array([2, 3, 4])
  assert_true(!self.is_subset(other))
}
