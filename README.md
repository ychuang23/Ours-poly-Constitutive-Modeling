# Modified Johnson–Cook model for Incoloy 907

**English** · [中文版](README.zh-CN.md)

We developed **Ours-Poly**, a modified Johnson–Cook model for Incoloy 907 across a wide range of temperatures and strain rates. 

Our [Abaqus/Explicit VUHARD subroutine](vuhard_taylor.for) implements Ours-Poly. We evaluated the model by comparing predicted residual heights and mushroom-head diameters with measurements from Taylor impact tests.


## Availability and license

**This research involves a confidential project.**

We release selected components under the [MIT License](LICENSE).



## Constitutive model




The flow stress combines strain hardening $H$, strain rate–temperature coupling $R$, and thermal softening $S$. Equations (34)–(36) and (43) of the paper give the underlying model.

$$
\sigma_y=HRS,\qquad H=A+Bp^n,\qquad
R=1+C_1\tanh(Cq)\frac{T}{T_r}
$$

$$
S=\sqrt{\frac{E_T}{E_{\mathrm{ref}}}
\frac{1+\nu_{\mathrm{ref}}}{1+\nu}
\frac{T_m-T}{T_m-T_r}}
$$


> [!IMPORTANT]
> **Measuring and assigning the elastic modulus**
>
> At a given temperature, the initial slopes of the measured stress–strain curves varied with strain rate. For both JC-W and Ours-Poly, we used the experimentally determined initial slope as the initial elastic modulus for each corresponding test condition.
>
> $$
> \boldsymbol{E_T \equiv E_{\mathrm{init}}(T,\dot{\varepsilon})}
> $$
>
> **Here, each pair $\boldsymbol{(T,\dot{\varepsilon})}$ identifies a discrete test condition. The experimentally determined initial elastic modulus for each condition is used directly, without assuming a continuous functional relationship between the intrinsic Young’s modulus and strain rate.**


At each material point, $p$ is the equivalent plastic strain, $\dot p$ its rate, and $T$ the current absolute temperature. The logarithmic strain rate ratio $q$ is regularized at low rates.




**Each material card holds a fixed modulus for the selected test condition.** `props(9)` and `props(11)` specify the measured and reference moduli, respectively. The local temperature and strain rate evolve during the analysis while both moduli stay fixed. Abaqus defines the elastic response separately through `*Elastic`.

At the reference room temperature $T=T_r$, with $\nu=\nu_{\mathrm{ref}}$, the correction factors in Eqs. (8) and (43) both reduce to

$$
F_3=\sqrt{\frac{E_{\mathrm{init}}(T_r,\dot{\varepsilon})}{E_{\mathrm{ref}}}}.
$$

**At room temperature, the correction factor equals one only when the two moduli match.**

## How VUHARD computes the flow stress

1. [Validate inputs](vuhard_taylor.for#L9-L62). Check that all 12 material parameters are present, finite, and within their admissible ranges.
2. [Precompute shared terms](vuhard_taylor.for#L64-L71). Evaluate the thermal prefactor, the hardening power at the transition strain, and the logarithmic constants once per block.
3. [Read the material point state](vuhard_taylor.for#L73-L95). Read $p$, $\dot p$, and $T$. At or above the melting point, set the yield stress and all three derivatives to zero.
4. [Evaluate strain hardening](vuhard_taylor.for#L97-L109). A cubic transition between $0$ and $10^{-6}$ plastic strain joins the power law with a finite slope at the origin.
5. [Evaluate rate dependence](vuhard_taylor.for#L111-L130). Set $q=0$ for $\dot p\leq\dot p_0$ and $q=\ln(\dot p/\dot p_0)$ for $\dot p\geq2\dot p_0$. A smooth transition connects these regimes. The routine imposes no upper rate cutoff.
6. [Evaluate thermal softening](vuhard_taylor.for#L132-L142). Over the last 1 K below melting, smoothly bring the softening factor and its temperature derivative to zero.
7. [Return the stress and derivatives](vuhard_taylor.for#L144-L154). Use the same piecewise functions for $\sigma_y$ and its partial derivatives with respect to $p$, $\dot p$, and $T$.

## Material parameters

Enter the properties in the order below under `*Plastic, hardening=USER, properties=12`. We recommend double precision (`double=both`).

| `props` | Variables | Meaning | Units |
|---|---|---|---|
| 1–3 | `a`, `b`, `n` | Initial stress parameter, hardening coefficient, hardening exponent | MPa, MPa, 1 |
| 4–6 | `c1`, `c`, `rate0` | Coupling amplitude, rate coefficient, reference strain rate | 1, 1, s⁻¹ |
| 7–8 | `tr`, `tm` | Reference temperature, melting point | K, K |
| 9–10 | `et`, `nu` | Initial elastic modulus and Poisson’s ratio for the test condition | MPa, 1 |
| 11–12 | `eref`, `nuref` | Reference elastic modulus and Poisson’s ratio | MPa, 1 |



## Paper

**Wide-range constitutive modeling with multi-fidelity physics-guided neural network**

Yichen Huang, Junjie Yang, Yuning Zhang. *International Journal of Mechanical Sciences*, 311 (2026), 111146.

**DOI** [10.1016/j.ijmecsci.2026.111146](https://doi.org/10.1016/j.ijmecsci.2026.111146)
