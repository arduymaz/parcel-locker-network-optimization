# Parcel Locker Network Optimization

Decides how many parcel locker stations to open, where to open them, and how many lockers each one needs, to maximize daily profit. Written in OPL and solved with IBM ILOG CPLEX Optimization Studio.

The project is based on Deutsch and Golany (2018). It solves their model as an Uncapacitated Facility Location Problem (UFLP), then extends it with a capacity limit per station (CFLP).

![Profit and lost demand with and without a capacity limit](comparison.png)

## The problem

Every station has a daily setup cost. Opening fewer stations saves that cost, but customers then travel further, so the company pays larger discounts and loses some orders. The model finds the best balance.

## The models

**1. Cost transformation.** For each distance layer $u$, lost revenue and the customer discount are combined into one cost per order:

$$\gamma_u = R(1 - \rho^u) + C_d^u \rho^u$$

Here $R$ is the revenue per order, $\rho^u$ is the share of customers willing to travel to layer $u$, and $C_d^u$ is the discount they receive. The cost of serving node $i$ from node $j$ is then $C_{ij} = Q_i \gamma_u$, where $Q_i$ is the daily demand of node $i$.

**2. Base model (UFLP).** $x_j$ is 1 if a station opens at node $j$, and $z_{ij}$ is the share of node $i$ assigned to node $j$.

$$\min \sum_i f_i x_i + \sum_i \sum_j C_{ij} z_{ij}$$

$$\sum_j z_{ij} = 1 \quad \forall i \qquad\qquad z_{ij} \le x_j \quad \forall i, j$$

**3. My extension (CFLP).** The original model has no limit on the size of a station. I added one:

$$\sum_i \rho(i,j) Q_i z_{ij} \le MaxCap \cdot x_j \quad \forall j$$

Here $\rho(i,j)$ is the willingness rate of the layer that contains the distance between $i$ and $j$.

## Results

The models are solved for the 3-node example of the article, with a demand of 1, 2 and 3 orders per day.

| | UFLP (no limit) | CFLP (MaxCap = 4) |
|---|---|---|
| Open stations | Node 2 | Nodes 2 and 3 |
| Objective value | 4.300 | 4.575 |
| Daily net profit | 7.700 | 7.425 (−3.57%) |
| Orders served | 5.80 of 6 | 5.95 of 6 |
| Lost demand | 3.33% | 0.83% |
| Lockers needed | 6 at Node 2 | 3 at Node 2, 3 at Node 3 |

The capacity limit forces a second station to open. Profit falls slightly, but fewer customers are lost because those at Node 3 no longer have to travel.

### CPLEX Studio output

Base model (UFLP):

![CPLEX Studio output of the base model](uflp-result.png)

Extended model (CFLP, MaxCap = 4):

![CPLEX Studio output of the extended model](cflp-result.png)

### Effect of the setup cost

![Daily net profit for different setup costs](sensitivity.png)

Without a capacity limit, the best network depends on the daily setup cost $f$ of a station:

| Setup cost | Best network |
|---|---|
| $f$ > 1.725 | Node 2 only |
| 0.575 < $f$ < 1.725 | Nodes 2 and 3 |
| $f$ < 0.575 | All three nodes |

### Differences from the article

Two values printed in the article's 3-node example do not match my calculation. The optimal solution is not affected.

- **Orders served by Node 2 (Example 2):** the article gives 4.85, but its own formula gives 2 + (1 + 3) × 0.95 = **5.80**. Lost demand is therefore 3.33% instead of 19.17%, and the station needs 6 lockers instead of 5.
- **Objective value for stations at Nodes 1 and 2 (Table 1):** the article gives −6.725, but the calculation gives 4 − 2 − 4 − 3 × 1.5 × 0.95 = **−6.275**.

## Files

| File | Content |
|---|---|
| `uflp.mod` | Base model without a capacity limit |
| `uflp.dat` | Data for the base model |
| `cflp.mod` | Extended model with a capacity limit |
| `cflp.dat` | The same data, plus `MaxCap = 4` |

## How to run

You need IBM ILOG CPLEX Optimization Studio.

**In the Studio:** create an OPL project, add a `.mod` file and the `.dat` file with the same name to a run configuration, and run it. The results appear in the *Scripting log* tab.

**From the command line:**

```
oplrun uflp.mod uflp.dat
oplrun cflp.mod cflp.dat
```

## Limitations

The results come from one small example and should not be generalized without testing larger networks. The article also includes a 96-node Toronto case, but it does not publish the distances between the nodes, so that case could not be solved again here.

## About

AI tools were used as an aid during development.

## Reference

Deutsch, Y., & Golany, B. (2018). A parcel locker network as a solution to the logistics last mile problem. *International Journal of Production Research, 56*(1–2), 251–261. https://doi.org/10.1080/00207543.2017.1395490
