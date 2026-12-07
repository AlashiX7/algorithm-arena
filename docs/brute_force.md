# Brute Force Candidate Generation

The engine visits pairs with the second index greater than the first in the stable input map order. This emits each pair once and never compares a vehicle to itself. Every pair receives the shared AABB test.

```text
for i in 0 .. n-1:
  for j in i+1 .. n-1:
    candidate = (id[i], id[j])
    if AABB(id[i]) intersects AABB(id[j]): confirm candidate
```

Candidate work is Θ(n²); retaining all candidate pairs needs Θ(n²) space. This method is easy to verify and is suitable for small scenes or a correctness reference.
