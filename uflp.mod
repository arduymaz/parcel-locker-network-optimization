// Parcel locker network: uncapacitated model (UFLP)
// Based on Deutsch and Golany (2018), Problem 9
// Run with: uflp.dat

// Sets and Dimensions
int n = ...;               // Number of nodes (neighborhoods)
int m = ...;               // Maximum number of distance layers
range I = 1..n;
range U = 0..m;

// Parameters
float Q[I] = ...;          // Daily order demand at node i
float f[I] = ...;          // Facility setup and operational cost
float R = ...;             // Revenue per order
float rho[U] = ...;        // Customer willingness rate by distance layer
float Cd[U] = ...;         // Delivery cost discount by distance layer
float d[I][I] = ...;       // Distance matrix between nodes
float D[U] = ...;          // Layer distance thresholds (D[0]=0, D[1]=1, ...)

// Auxiliary Parameters Calculation (Phase I: UFLP Transformation)
float gamma[U];
float C[I][I];

execute INITIALIZE {
  for (var u in U) {
    gamma[u] = R * (1 - rho[u]) + Cd[u] * rho[u];
  }
  for (var i in I) {
    for (var j in I) {
      if (i == j) {
        C[i][j] = Q[i] * gamma[0]; // Home node (layer u=0)
      } else {
        var assigned = false;
        for (var u = 1; u <= m; u++) {
          if (d[i][j] > D[u-1] && d[i][j] <= D[u]) {
            C[i][j] = Q[i] * gamma[u];
            assigned = true;
            break;
          }
        }
        // If distance exceeds D[m], customers do not travel (rho=0 case)
        if (!assigned) {
          C[i][j] = Q[i] * R;
        }
      }
    }
  }
}

// Decision Variables
dvar boolean x[I];         // 1 if locker opened at node i
dvar float+ z[I][I];       // Fraction of node i demand assigned to node j

// Objective Function & Constraints (Phase II: Problem 9)
minimize
  sum(i in I) f[i] * x[i] + sum(i in I, j in I) C[i][j] * z[i][j];

subject to {
  forall(i in I)
    ctDemand: sum(j in I) z[i][j] == 1;
  forall(i in I, j in I)
    ctOpen: z[i][j] <= x[j];
}

// Post-Processing (Phase III: True Profit Recovery & Locker Sizing)
execute DISPLAY {
  var totalPotentialRev = 0.0;
  for (var i in I) { totalPotentialRev += R * Q[i]; }
  var uflpCost = cplex.getObjValue();
  var netProfit = totalPotentialRev - uflpCost;
  writeln("UFLP Objective Function Value (Cost~): ", uflpCost);
  writeln("Original Paper Objective Function (7a): ", -netProfit);
  writeln("Daily Net Profit: ", netProfit);
  writeln("-----------------------------------------");
  for (var j in I) {
    if (x[j] > 0.5) {
      var servedOrders = 0.0;
      for (var i in I) {
        if (z[i][j] > 1e-6) {
          if (i == j) {
            servedOrders += Q[i] * rho[0] * z[i][j];
          } else {
            for (var u = 1; u <= m; u++) {
              if (d[i][j] > D[u-1] && d[i][j] <= D[u]) {
                servedOrders += Q[i] * rho[u] * z[i][j];
                break;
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
