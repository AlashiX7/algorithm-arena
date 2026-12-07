# Complexity Analysis

| Algorithm | Best time | Average time | Worst time | Extra space |
|---|---:|---:|---:|---:|
| Brute Force pair generation | Θ(n²) | Θ(n²) | Θ(n²) | Θ(n²) candidates |
| Spatial Grid broad phase | distribution dependent | distribution dependent | O(M + Σ k²) | O(M + P) |
| Linear Search | O(1) | O(n) | O(n) | O(1) |
| Binary Search (iterative) | O(1) | O(log n) | O(log n) | O(1) |
| Bubble Sort (early exit) | O(n) | O(n²) | O(n²) | O(1) |
| Selection Sort | O(n²) | O(n²) | O(n²) | O(1) |
| Insertion Sort | O(n) | O(n²) | O(n²) | O(1) |
| Merge Sort | O(n log n) | O(n log n) | O(n log n) | O(n) |

Here `M` is total object-cell memberships, `k` is occupancy in each cell (summed across cells), and `P` is the unique candidate count. The grid bound depends on memberships and local occupancies; no distribution-independent subquadratic guarantee is claimed.
