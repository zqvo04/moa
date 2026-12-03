# Step 11 — MLP 레시피 묶음 교체 (블렌딩 안의 MLP)

- 노트북: `notebooks/11_mlp_recipe.ipynb` (Kaggle CPU 커널, 서브에이전트 실행)
- 폴드: Step 2의 `folds.csv` (K=5, SEED=42, CUTOFF=20). 새 MLP의 seed는 0~4
- 결정 기준: 전체 CV + R1 (b). 기준선 **blend (LR + 기존 MLP, w=0.5), 전체 CV 0.01778** (Step 10)

## 사전 등록 (실행 전, 2026-12-03)
- 가설: 기존 MLP는 규제와 학습 설정이 약해서(wd 0, 20 epoch 고정, 1층, seed 1개) 아는 약물을 외우는 쪽으로 치우쳤다. 학습 설정을 표준 레시피로 바꾸면 MLP 단독 성능이 좋아지고, 그 결과 블렌딩도 좋아진다
- 바꾸는 것: **MLP 레시피 한 묶음** (사용자 결정: 한 번에 교체. 어느 요소가 효과를 냈는지는 이번 실험으로 알 수 없다)

| 요소 | 기존 (Step 6C) | 새 레시피 |
|---|---|---|
| 입력 | 표준화 | g-/c-에 RankGauss(QuantileTransformer, normal, 100분위) → 표준화. fold-train으로만 fit |
| 구조 | 874→256→206, dropout 0.5 | 874→512→512→206, 층마다 BatchNorm + ReLU + dropout 0.5 |
| 최적화 | Adam lr 1e-3, wd 0 | AdamW wd 1e-5, OneCycleLR (max_lr 1e-2) |
| epoch | 20 고정 | 25 고정 (early stopping 없음, 중첩 CV 비용 때문) |
| seed | 1개 (42) | 5개 (0~4) 예측 평균 |

- 값은 결과를 보기 전에 정했다 (MoA 공개 노트북에서 흔한 기본값으로 기억 [미검증]). 여러 값을 시도하지 않음 → 승자의 저주 없음
- 고정: LR C=0.003, batch 256, 클리핑 [1e-5, 1−1e-5], w 후보 {0, 0.1, …, 1}, w 선택 방법은 Step 10과 같음 (나머지 4개 폴드의 OOF로 선택)
- 결정 규칙 R1: 폴드별 d = blend_new − blend (전체 CV) 5개가 모두 음수이면 채택
- 기준선 재현 assert: LR 전체 CV 0.01807, blend 0.01778
- 확인 제출: LR + MLP_new, w는 5개 폴드 OOF 전체로 선택

### 예측
- 사용자: (결과 공개 전에 받음)
- Claude: MLP_new 단독 전체 CV ≈ 0.0180 (기존 0.01846), w ≈ 0.6, blend_new ≈ 0.01760 (d ≈ −0.0002), R1 채택. 근거: 규제 + seed 평균은 분산을 줄이지만, Step 10에서 효과를 1.8배 과대평가했으므로 처음 생각한 값(−0.0004)을 절반으로 줄임
