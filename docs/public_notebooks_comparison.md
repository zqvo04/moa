# 공개 노트북 비교 (2회차 완주 후, 2026-12-03)

- 출처: Kaggle 공개 노트북 8개 코드 (서브에이전트가 읽기만 함. 실행·제출 없음). 아래 CV/LB는 **작성자가 적은 값**이고, 우리가 검증하지 않았다
- 우리: LR(C=0.003) 0.6 + MLP 0.4, 전체 CV 0.01758, **LB public 0.01898 / private 0.01667**

## 1. 점수표 (작성자 기재값)
| 노트북 | 모델 | CV (작성자) | LB (public으로 추정) |
|---|---|---|---|
| kushal1506 | MLP 2048×2, WN, RankGauss + PCA | 0.01446 | 0.01859 |
| riadalmadani | 같은 계열, hidden 1500, label smoothing 0.001 | 0.0145 | 0.01839 |
| hiramcho | TabNet | 0.01650 | 0.01848 |
| vikazrajpurohit | MLP 3개 블렌드 (MODEL1은 약물 단위 CV) | 0.0156 / 0.0158 / 0.0159 | 0.01825 |
| 우리 | LR + MLP | 0.01758 | 0.01898 |

## 2. CV는 비교 불가 (사실)
| 차이 | 그들 | 우리 | CV에 미치는 방향 |
|---|---|---|---|
| 분할 | 대부분 행 단위 MSKF | 약물 단위 (빈출 약물만 행 단위) | 행 단위가 낮게 나옴 (누수) |
| ctl 행 | 손실 0으로 평균에 포함 | 제외 | 포함하면 × 21,948/23,814 = 0.922 → 우리 기준 ≈ 0.0162 |
| epoch | valid 손실이 최저인 epoch의 OOF | 25 epoch 고정 | valid로 고른 값 → 낙관적 |
- → 공통 잣대는 public LB 하나뿐. 차이 ≈ 0.0004~0.0007

## 3. 주요 차이와 점수 기여 가설
| 순위 | 차이 | 근거 | 상태 |
|---|---|---|---|
| 1 | **MLP 레시피** (폭 1024~2048, weight norm, 입력 dropout 0.2 / 은닉 0.2~0.4, PCA 성분 추가 + VarianceThreshold) | 그들의 MLP **하나**가 우리 블렌드보다 LB가 좋다. 우리 MLP 단독은 LR보다 나쁨 (전체 CV 0.01967 대 0.01807) | [가설] 어느 요소인지 미분해 |
| 2 | 폴드 모델 × seed 평균으로 test 예측 (5~10 폴드 × 6~7 seed) | 우리는 전체 train에 5 seed | [가설] 분산 감소 |
| 3 | 다양한 모델 블렌딩 (MLP, TabNet, CNN, ResNet) | 1위 팀 블렌드 6~7종 | [가설] Step 10 학습(엇갈림)과 같은 원리 |
| 4 | nonscored로 **사전학습 → scored로 미세조정** | thehemen, kailex, 1위 2-stage | 우리 Step 8(동시 학습)은 실패 → 방식이 다름 |
| 5 | label smoothing 0.001 | 보정(calibration) 계열 | [가설] 효과 작음 |
| 6 | 전처리를 train+test로 fit (transductive) | PCA·VT·Quantile 다수 | [가설] 효과 작음. 교훈 3 위반 소지 |

## 4. 다음 실험 후보 (사용자 결정)
- A: MLP 폭 512 → 1024 + weight norm (1번 분해 시작)
- B: MLP 입력에 PCA 성분 추가 (fold-train fit)
- C: nonscored 사전학습 → 미세조정
