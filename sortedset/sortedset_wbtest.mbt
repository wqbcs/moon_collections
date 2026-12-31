///|
fn check_invariants(s : SortedSet[Int32]) -> Bool {
  let keys = s.keys
  let mut i = 0
  while i + 1 < keys.length() {
    if keys[i].compare(keys[i + 1]) >= 0 {
      return false
    }
    i = i + 1
  }
  keys.length() == s.len()
}

///|
test "sortedset_whitebox_random_ops_keep_invariants" {
  let s = SortedSet::new()
  let mut seed = 7
  let mut step = 0
  while step < 500 {
    seed = (seed * 37 + 11) % 401
    let key = seed % 200
    if step % 3 == 0 {
      ignore(s.remove(key))
    } else {
      ignore(s.insert(key))
    }
    if step % 25 == 0 {
      assert_true(check_invariants(s))
    }
    step = step + 1
  }
  assert_true(check_invariants(s))
}

///|
test "sortedset_whitebox_algebra_results_sorted" {
  let a = SortedSet::from_array([1, 4, 7, 9])
  let b = SortedSet::from_array([2, 4, 6, 8, 9])
  assert_true(check_invariants(a.union(b)))
  assert_true(check_invariants(a.intersect(b)))
  assert_true(check_invariants(a.difference(b)))
  assert_true(check_invariants(a.symmetric_difference(b)))
}

///|
test "sortedset_whitebox_fingerprint_matches_ordered_eq" {
  let a = SortedSet::from_array([2, 4, 6])
  let b = SortedSet::from_array([6, 2, 4])
  let c = SortedSet::from_array([2, 4, 7])
  assert_true(
    @traits.Deterministic::ordered_eq(a, b) ==
    (
      @traits.Deterministic::fingerprint(a) ==
      @traits.Deterministic::fingerprint(b)
    ),
  )
  assert_true(
    @traits.Deterministic::ordered_eq(a, c) ==
    (
      @traits.Deterministic::fingerprint(a) ==
      @traits.Deterministic::fingerprint(c)
    ),
  )
}
