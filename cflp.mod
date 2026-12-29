// Parcel locker network: capacitated model (CFLP)
// Based on Deutsch and Golany (2018), Problem 9, extended with a capacity limit
// Run with: cflp.dat

int n = ...;               // Number of nodes (neighborhoods)
int m = ...;               // Maximum number of distance layers
range I = 1..n;
range U = 0..m;

float Q[I] = ...;          // Daily order demand at node i
float f[I] = ...;          // Facility setup and operational cost
float R = ...;             // Revenue per order
float rho[U] = ...;        // Customer willingness rate by distance layer
float Cd[U] = ...;         // Delivery cost discount by distance layer
float d[I][I] = ...;       // Distance matrix between nodes
float D[U] = ...;          // Layer distance thresholds (D[0]=0, D[1]=1, ...)
int MaxCap = ...;          // Maximum locker compartments per site (MaxCap = 4)

float gamma[U];
float C[I][I];

execute INITIALIZE {
  for (var u in U) { gamma[u] = R * (1 - rho[u]) + Cd[u] * rho[u]; }
  for (var i in I) {
    for (var j in I) {
      if (i == j) { C[i][j] = Q[i] * gamma[0]; }
      else {
        var assigned = false;
        for (var u = 1; u <= m; u++) {
          if (d[i][j] > D[u-1] && d[i][j] <= D[u]) {
            C[i][j] = Q[i] * gamma[u]; assigned = true; break;
          }
        }
        if (!assigned) { C[i][j] = Q[i] * R; }
      }
    }
  }
}

dvar boolean x[I];
dvar float+ z[I][I];

minimize
  sum(i in I) f[i] * x[i] + sum(i in I, j in I) C[i][j] * z[i][j];

subject to {
  forall(i in I) ctDemand: sum(j in I) z[i][j] == 1;
  forall(i in I, j in I) ctOpen: z[i][j] <= x[j];
  forall(j in I)
    ctCapacity:
      sum(i in I) (
        (i == j ? Q[i] * rho[0] :
          sum(u in 1..m : d[i][j] > D[u-1] && d[i][j] <= D[u]) Q[i] * rho[u]
        ) * z[i][j]
      ) <= MaxCap * x[j];
}

execute DISPLAY {
  var totalPotentialRev = 0.0;
  for (var i in I) { totalPotentialRev += R * Q[i]; }
  var uflpCost = cplex.getObjValue();
  var netProfit = totalPotentialRev - uflpCost;
  writeln("CFLP Objective Function Value (Cost~): ", uflpCost);
  writeln("Original Paper Objective Function (7a): ", -netProfit);
  writeln("Daily Net Profit: ", netProfit);
  writeln("-----------------------------------------");
  for (var j in I) {
    if (x[j] > 0.5) {
      var servedOrders = 0.0;
      for (var i in I) {
        if (z[i][j] > 1e-6) {
          if (i == j) { servedOrders += Q[i] * rho[0] * z[i][j]; }
          else {
            for (var u = 1; u <= m; u++) {
              if (d[i][j] > D[u-1] && d[i][j] <= D[u]) {
                servedOrders += Q[i] * rho[u] * z[i][j]; break;
              }
            }
          }
        }
      }
      writeln("Opened Facility at Node: ", j,
              " | Daily Served Orders: ", servedOrders,
              " | Required Locker Size (Ceil): ", Math.ceil(servedOrders));
    }
  }
}
