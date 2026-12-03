# Step 13 — 실효 크기가 있는 weight decay (1e-1)

- 노트북: `notebooks/13_mlp_wd_strong.ipynb` (Step 12 노트북에서 WD_NEW만 1e-3 → 1e-1)
- 폴드: Step 2의 `folds.csv` (K=5, SEED=42, CUTOFF=20). MLP seed 0~4
- 결정 기준: 전체 CV + R1 (b). 기준선 **LR 0.7 + MLP(Step 11 설정, wd 1e-5) 0.3, 전체 CV 0.01763**

## 사전 등록 (실행 전, 2026-12-03)
- 배경: Step 12의 wd 1e-3은 누적 축소 ≈ 1%로 사실상 무효였다
- 바꾸는 것 하나: AdamW **weight decay 1e-5 → 1e-1**. 나머지는 Step 11 설정 그대로
- 값 선택 근거 (실행 전 한 번만 정함): 누적 축소 ≈ exp(−1700 × 5e-3 × 0.1) ≈ 0.43, 즉 규제가 없다면 가중치가 약 57% 줄어드는 크기. 효과가 확실히 나타날 수준
- 주의 [가설]: BatchNorm 바로 앞의 두 Linear 층은 크기가 바뀌어도 출력이 같다. 실제로 함수를 규제하는 것은 마지막 512→206 층과 BN의 γ/β다. 마지막 층이 줄면 logit이 0 쪽으로 당겨져 예측의 확신이 약해질 수 있다
- w 선택, 결정 규칙 R1, 기준선 재현 assert(LR 0.01807, blend 0.01763), 출력 표기: Step 12와 같음 (`MLP_new` = wd 1e-1)
- 확인 제출: LR + MLP(wd 1e-1), w는 5개 폴드 OOF 전체로 선택

### 예측
- 사용자: (대기)
- Claude: (사용자 예측 뒤 작성)
