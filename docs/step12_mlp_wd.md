# Step 12 — 블렌딩 안의 MLP weight decay 강화

- 노트북: `notebooks/12_mlp_wd.ipynb` (Kaggle CPU 커널, 서브에이전트 실행)
- 폴드: Step 2의 `folds.csv` (K=5, SEED=42, CUTOFF=20). MLP seed 0~4
- 결정 기준: 전체 CV + R1 (b). 기준선 **LR 0.7 + MLP(Step 11 설정, wd 1e-5) 0.3, 전체 CV 0.01763**

## 사전 등록 (실행 전, 2026-12-03)
- 가설 (사용자): MLP의 규제를 강화하면 외우기가 줄어 처음 보는 약물 손실이 줄고, 블렌딩이 좋아진다
- 반대 가능성 (Claude): 블렌딩 안에서 MLP는 빈출 약물을 맡는다. 규제를 강화하면 LR과의 엇갈림이 줄어, MLP 단독은 좋아져도 블렌딩은 나빠질 수 있다
- 바꾸는 것 하나 (사용자 선택 1번): AdamW **weight decay 1e-5 → 1e-3**. 나머지는 Step 11 설정 그대로 (RankGauss, 512×2 + BN, dropout 0.5, OneCycle max_lr 1e-2, 25 epoch, seed 5개 평균)
- 값 1e-3은 실행 전에 한 번만 정했다 (여러 값을 시도하지 않음)
- w 선택: Step 10과 같은 방법 (나머지 4개 폴드의 OOF로 선택). 기준선 blend와 새 blend 모두 같은 방법으로 w를 다시 고른다
- 결정 규칙 R1: 폴드별 d = blend(wd 1e-3) − blend(wd 1e-5) 5개가 모두 음수이면 채택
- 기준선 재현 assert: LR 0.01807, blend 0.01763
- 출력 표기: `MLP` = wd 1e-5 (기준선), `MLP_new` = wd 1e-3, `blend` = 기준선, `blend_new` = 실험
- 확인 제출: LR + MLP(wd 1e-3), w는 5개 폴드 OOF 전체로 선택

### 예측
- 사용자: blend_new ≈ 0.0173 (d ≈ −0.00033). 근거: MLP 규제를 강화해 외우기 감소
- Claude: MLP 단독 0.01967 → ≈ 0.0193 (좋아짐), 빈출 약물 CV는 나빠짐, w 0.3 → 0.4, blend_new d ≈ 0 (−0.00005 ~ +0.00005), R1 기각. 근거: 단독 개선과 엇갈림 감소가 서로 상쇄됨 [가설]
