# Incoloy 907 合金的改进 Johnson–Cook 本构模型

[English](README.md) · **简体中文**

我们提出了改进 Johnson–Cook 模型 **Ours-Poly**，描述 Incoloy 907 合金在宽温度和应变率范围内的塑性变形。

本仓库提供 Ours-Poly 的 [Abaqus/Explicit VUHARD 实现](vuhard_taylor.for)。我们将模拟得到的残余高度和蘑菇头直径与泰勒杆撞击试验的实测值进行对比，检验模型的预测能力。


## 开源范围与许可

**本研究涉及保密项目，开源范围遵循项目保密要求。**
本仓库采用 [MIT 许可证](LICENSE)。


## 本构模型

模型将应变硬化 $H$、应变率与温度耦合 $R$、温度软化 $S$ 组合为流动应力。论文式（34）至（36）和式（43）给出其基本形式。

$$
\sigma_y=HRS,\qquad H=A+Bp^n,\qquad
R=1+C_1\tanh(Cq)\frac{T}{T_r}
$$

$$
S=\sqrt{\frac{E_T}{E_{\mathrm{ref}}}
\frac{1+\nu_{\mathrm{ref}}}{1+\nu}
\frac{T_m-T}{T_m-T_r}}
$$

这里$p$、$\dot p$ 和 $T$ 分别为材料点的等效塑性应变、等效塑性应变率和当前绝对温度。$q$ 为经低速率平滑处理的对数应变率比。

> [!IMPORTANT]
> **弹性模量的试验测定与取值方式**
>
> 在相同温度下，不同应变率对应的实测应力–应变曲线的初始弹性段斜率存在明显差异。因此，在 JC-W 和 Ours-Poly 本构模型的计算过程中，均采用各试验工况下实测应力–应变曲线的初始弹性段斜率作为相应工况的初始弹性模量。
>
> $$
> \boldsymbol{E_T \equiv E_{\mathrm{init}}(T,\dot{\varepsilon})}
> $$
>
> **其中，每一组温度与应变率组合 $\boldsymbol{(T,\dot{\varepsilon})}$ 均对应一个离散的试验工况。计算过程中直接采用各工况下试验测定的初始弹性模量，不预设材料本征杨氏模量与应变率之间存在连续的函数关系。**

**每张材料卡使用固定的工况模量。** `props(9)` 和 `props(11)` 分别给出工况模量和参考模量。材料点的温度与应变率在计算中更新，模量取值保持不变。Abaqus 的 `*Elastic` 单独定义弹性响应。

在参考室温 $T=T_r$ 下，若 $\nu=\nu_{\mathrm{ref}}$，论文式（8）和式（43）中的修正项均化为

$$
F_3=\sqrt{\frac{E_{\mathrm{init}}(T_r,\dot{\varepsilon})}{E_{\mathrm{ref}}}}.
$$

**室温下，只有工况初始弹性模量等于参考弹性模量，修正项才等于 1。**

## VUHARD 计算流程

1. [检查输入](vuhard_taylor.for#L9-L62)。读取 12 个材料参数，检查数值是否有限、是否满足取值条件。
2. [预计算公共系数](vuhard_taylor.for#L64-L71)。计算软化系数、应变过渡点的幂和对数常量。
3. [读取材料点状态](vuhard_taylor.for#L73-L95)。逐点读取 $p$、$\dot p$ 和 $T$。达到熔点时，屈服应力与三个偏导数均置零。
4. [计算应变硬化](vuhard_taylor.for#L97-L109)。在 $0$ 至 $10^{-6}$ 的塑性应变区间用三次多项式平滑连接幂律，避免零应变处斜率发散。
5. [计算速率效应](vuhard_taylor.for#L111-L130)。当 $\dot p\leq\dot p_0$ 时取 $q=0$，当 $\dot p\geq2\dot p_0$ 时取 $q=\ln(\dot p/\dot p_0)$，两段之间平滑过渡。高应变率不设截断上限。
6. [计算温度软化](vuhard_taylor.for#L132-L142)。在熔点以下最后 1 K 内，使软化项及其温度导数平滑降至零。
7. [返回应力和偏导数](vuhard_taylor.for#L144-L154)。用同一组分段函数计算 $\sigma_y$ 及其对 $p$、$\dot p$ 和 $T$ 的偏导数。

## 材料参数

在 `*Plastic, hardening=USER, properties=12` 中按下表顺序输入。建议使用双精度 `double=both`。

| `props` | 源码变量 | 含义 | 单位 |
|---|---|---|---|
| 1–3 | `a`, `b`, `n` | 初始应力参数、硬化系数、硬化指数 | MPa, MPa, 1 |
| 4–6 | `c1`, `c`, `rate0` | 耦合幅值、速率系数、参考应变率 | 1, 1, s⁻¹ |
| 7–8 | `tr`, `tm` | 参考温度、熔点 | K, K |
| 9–10 | `et`, `nu` | 工况初始弹性模量、泊松比 | MPa, 1 |
| 11–12 | `eref`, `nuref` | 参考弹性模量、参考泊松比 | MPa, 1 |


## 相关论文

**Wide-range constitutive modeling with multi-fidelity physics-guided neural network**

Yichen Huang, Junjie Yang, Yuning Zhang. *International Journal of Mechanical Sciences*, 311 (2026), 111146.

**DOI** [10.1016/j.ijmecsci.2026.111146](https://doi.org/10.1016/j.ijmecsci.2026.111146)
