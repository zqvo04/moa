# Step 0 — MoA 예측 이론적 배경 (참조 문서)

> 대회: Kaggle "Mechanisms of Action (MoA) Prediction" (`lish-moa`)
> 작성: 2026-11-30 / 웹 조사 기반. 출처는 문서 하단.
>
> **신뢰도 태그**
> - **[출처]** 외부 자료로 확인됨 (각주 번호)
> - **[미확인]** 기억 기반. Kaggle 페이지가 JS 렌더링이라 원문 확인 실패 → Step 1에서 데이터/대회 페이지로 직접 검증
> - **[가설]** 추론. 사실 아님
>
> 상위권 솔루션 기법은 CLAUDE.md §7 규칙(혼자 1회 완주 후 열람)에 따라 의도적으로 제외함.

---

## 1. 한 줄 요약

약물 처리된 세포의 **유전자 발현(L1000)** + **세포 생존율(PRISM류)** 프로파일로부터, 그 약물의 **작용기전(MoA) 206개**를 **다중 라벨 확률**로 예측. 평가는 **열 평균 log loss**.

| 항목 | 내용 | 신뢰도 |
|---|---|---|
| 주최 | Laboratory for Innovation Science at Harvard (LISH) | [출처 4] |
| 과제 | 다중 라벨 이진 분류 (라벨 상호배타 아님) | [출처 4] |
| 기간 | 2020년 가을 (9~12월) | [미확인] |
| 제출 | 코드 대회(노트북 제출, 인터넷 off) [미확인] / late submission 가능 [사용자 확인, 2026-12-01] |

---

## 2. 생물학 배경

### 2.1 MoA (Mechanism of Action)란
- 약물이 **어떤 분자 표적에 어떤 방식으로** 작용하는지에 대한 라벨. 예: `proteasome_inhibitor`, `nfkb_inhibitor`, `egfr_inhibitor`, `dopamine_receptor_antagonist`.
- 형태: `<표적>_<작용방식>` (inhibitor / antagonist / agonist / blocker …).
- 한 약물이 여러 표적에 작용 가능 → **다중 라벨**. (예: 다중 키나아제 억제제)
- 실무 의미: 신약 후보의 기전을 프로파일만으로 추정 → 약물 재창출, 독성/부작용 추정.

### 2.2 Connectivity Map (CMap) 가설
- 핵심 가정: **같은 기전의 약물은 세포에 비슷한 전사 반응 "서명(signature)"을 남긴다.**
- 따라서 미지 약물의 서명을 기지 약물들의 서명과 비교 → 기전 추론.
- 한계 [가설]: 같은 표적이라도 용량·시간·세포 맥락에 따라 서명이 달라질 수 있음 → 모델 성능 상한 요인.

### 2.3 L1000 — `g-` 특성의 원천
| 사실 | 신뢰도 |
|---|---|
| 1,058 probe = **978 landmark 전사체** + 80 control 전사체 | [출처 1] |
| landmark 978개는 직접 측정, 나머지 전사체는 계산으로 추론 (미측정 전사체의 81% 추론 가능) | [출처 1] |
| RNA-seq와 비교할 만한 재현성 | [출처 1] |
| CMap을 1,000배 이상 확장, NIH LINCS 컨소시엄, 130만+ 프로파일 (clue.io) | [출처 1] |
| 이 대회는 772개 `g-` 특성만 제공 (978 중 일부, 선정 기준 비공개) | 772개 [출처 4] / 선정 기준 [미확인] |

- **Landmark gene 개념**: 유전자 발현은 강하게 상관됨 → 소수 대표 유전자로 전체를 근사 가능. ML 관점에서 "이미 차원축소된 입력".
- 값의 스케일: 정규화된 z-score류로 알려짐 [미확인 → Step 1 히스토그램 확인].

### 2.4 PRISM — `c-` 특성의 원천
| 사실 | 신뢰도 |
|---|---|
| PRISM = Profiling Relative Inhibition Simultaneously in Mixtures | [출처 2] |
| 분자 바코드를 붙인 세포주를 **풀(pool)로 섞어** 약물 처리 → 바코드 상대 풍부도 = 생존율 대리지표 | [출처 2] |
| 25개 세포주 단위 풀 | [출처 2] |
| Repurposing 1차 스크린: 4,518 약물 × 578 암세포주, 2.5 μM | [출처 2] |
| 활성 약물 1,448개 중 774개(53%)가 비항암 목적 약물 | [출처 2] |
| 이 대회는 100개 `c-` 특성 (세포주 100개로 추정) | 100개 [출처 4] / 세포주 대응 [미확인] |

- 직관: 세포독성 약물(예: proteasome/HDAC 억제제)은 많은 세포주를 죽임 → `c-` 값이 일제히 크게 음수 [가설].
- `c-` 값 하한이 클리핑되어 있다는 관찰 [미확인].

### 2.5 실험 조건 변수
| 변수 | 값 | 의미 | 신뢰도 |
|---|---|---|---|
| `cp_type` | `trt_cp` / `ctl_vehicle` | 약물 처리 / 용매(vehicle)만 처리한 대조군 | [출처 4] |
| `ctl_vehicle` 라벨 | 정의상 MoA 없음 → 전부 0 | [출처 4] |
| `ctl_vehicle` 행 수 (train) | 1,866 | [출처 4, 요약본 기반] |
| `cp_time` | 24 / 48 / 72 h | 처리 후 측정 시간 | [출처 4] |
| `cp_dose` | D1 / D2 | 저/고 용량 | [출처 4] |

---

## 3. 데이터 구조

| 파일 | 내용 | 신뢰도 |
|---|---|---|
| `train_features.csv` | 23,814행. `sig_id` + `cp_type/cp_time/cp_dose` + `g-0..g-771` + `c-0..c-99` | [출처 4] |
| `test_features.csv` | 공개 test 3,982행. private test는 노트북 실행 시 교체 | 행 수 [출처 4] / 교체 방식 [미확인] |
| `train_targets_scored.csv` | 206개 이진 타깃 (채점 대상) | [출처 4] |
| `train_targets_nonscored.csv` | 402개 이진 타깃 (채점 제외, 같은 구조) | [출처 4, 요약본 기반] |
| `train_drug.csv` | 각 train 샘플의 익명 `drug_id`. 대회 시작 **후** 추가 공개 | [출처 4] |
| `sample_submission.csv` | 제출 형식 | [미확인] |

### 3.1 라벨 통계 (출처 4의 요약본 기반 → Step 1에서 재계산 필수)
- scored 양성 0개인 행: 9,367 / 23,814 (≈39%)
- 행당 scored 양성 최대 7개, 평균 0.707
- 최다 양성 타깃: `nfkb_inhibitor` 832, `proteasome_inhibitor` 726
- 양성이 극소수(1~수 개)인 타깃 다수 존재 [미확인 — 정확한 개수]

**함의**: 극단적 희소 다중 라벨. 대부분의 (행, 타깃) 셀이 0.

---

## 4. 평가지표: mean column-wise log loss

$$
\text{score} = -\frac{1}{M}\sum_{m=1}^{M}\frac{1}{N}\sum_{i=1}^{N}\Big[y_{im}\log \hat p_{im} + (1-y_{im})\log(1-\hat p_{im})\Big]
$$

N = test 샘플 수, M = scored 타깃 수(206). [출처 4]
예측값은 log(0) 방지를 위해 내부적으로 `[1e-15, 1-1e-15]` 클리핑되는 것으로 알려짐 [미확인].

### 4.1 토이 예제 (정답 y=1인 셀 하나)
| $\hat p$ | 손실 $-\log\hat p$ |
|---|---|
| 0.9 | 0.105 |
| 0.5 | 0.693 |
| 0.01 | 4.61 |
| 1e-15 | 34.5 |

→ **확신에 찬 오답이 폭발적으로 벌점**. 한 셀의 34.5가 수천 개 정답 셀의 작은 손실을 압도.

### 4.2 핵심 개념
| 개념 | 설명 | MoA 연결 |
|---|---|---|
| **Proper scoring rule** | log loss는 참 확률을 그대로 예측할 때 기대손실 최소 | 순위가 아니라 **확률값 자체**를 맞혀야 함 |
| **Calibration (보정)** | 예측 0.1인 셀들 중 실제 양성 비율이 10%인가 | 과신 모델은 AUC 좋아도 log loss 나쁨 |
| **Prior 베이스라인** | 타깃 m의 모든 셀에 train 양성률 $\pi_m$ 예측 | 손실 = 타깃별 이진 엔트로피 $H(\pi_m)$의 평균. 모든 모델이 넘어야 할 기준선 |
| **클리핑** | 예측을 $[\epsilon, 1-\epsilon]$로 제한 | 오답 셀당 최대 손실 상한 설정. 대가: 정답 셀에서 약간 손해 |
| **BCE = 지표** | 학습 손실(BCE)과 평가지표가 같은 함수 | 학습 손실을 바꾸는 기법(label smoothing 등)은 지표와의 트레이드오프 |

토이 계산: 양성률 $\pi=0.005$ 타깃에 상수 0.005 예측 → $H = -[0.005\ln0.005 + 0.995\ln0.995] \approx 0.031$.
같은 타깃에 1e-15 예측 → $0.005\times34.5 \approx 0.17$ (≈5.5배 나쁨).

---

## 5. 검증(Validation) 이론

### 5.1 행 단위 분할의 누수
- 같은 약물이 `cp_time`(3) × `cp_dose`(2) × 반복 실험으로 여러 행에 등장.
- 행 단위 KFold → 같은 약물이 train/valid 양쪽에 존재 → 모델이 "기전"이 아닌 "약물 지문"을 외워도 CV가 좋아짐 → **CV 과대평가**.
- 대응: `drug_id`(train_drug.csv) 기반 **그룹 분할**.
- CASMI 교훈 3(학습/평가 분리)과 동일 원리: 구조 클러스터 분할 ↔ 약물 분할.

### 5.2 테스트셋 전제 (교훈 2)
- 올바른 CV는 "테스트 약물이 train에 있는 약물인가, 새 약물인가"에 따라 달라짐.
- 이 질문은 Step 1에서 스스로 판단할 과제로 남김 (답 비공개).

### 5.3 다중 라벨 층화
- 희귀 타깃은 무작위 분할 시 일부 폴드에 양성 0개 → 그 폴드의 해당 타깃 손실이 불안정/무의미.
- **Multilabel stratified KFold**: 라벨 조합 분포를 폴드 간 균형 맞추는 분할 (iterative stratification, Sechidis et al. 2011).
- 실제 과제: **그룹(약물) 제약 + 다중 라벨 층화**를 동시에 만족시키는 설계.

### 5.4 비교 프로토콜 (CLAUDE.md §7 요약)
- 동일 폴드에서 paired 비교, 차이의 크기와 산포(폴드별 std / bootstrap) 보고.
- 다수 변형 중 최고 선택 = winner's curse (교훈 5) → 사전 등록한 결정 규칙으로만 채택.

---

## 6. 일반 ML 배경 (이 문제에 필요한 것만)

| 주제 | 왜 필요한가 |
|---|---|
| 다중 라벨 vs 다중 클래스 | softmax(합=1) 아닌 **타깃별 sigmoid** 출력 |
| 고차원 표 데이터 | 872개 수치 특성, 2.4만 행 → 과적합 위험, 정규화/차원축소 고려 |
| 특성 분포 변환 | 꼬리가 긴 분포를 모델 친화적으로 (정규화 계열) — 효과는 실험으로 판단 |
| 보조 타깃 | nonscored 402개를 보조 학습 신호로 쓸 수 있는가 — 실험 과제 |
| 대조군 규칙 | `ctl_vehicle` → 예측 0 (후처리 규칙) — 단, 0 정확히는 클리핑과 함께 고려 |

---

## 7. CASMI 교훈 매핑

| 교훈 | MoA에서의 형태 |
|---|---|
| 1. 문제 형태 분해 | 206개 독립 이진 문제? 상관된 라벨 구조? 희소성? |
| 2. 신호 전제가 test에도 성립? | 테스트 약물이 train 약물과 겹치는가 |
| 3. 학습/평가 분리 | `drug_id` 그룹 분할 |
| 4. 도메인 지식이 증거 선택 | `g-`=전사 서명, `c-`=세포독성, 시간/용량=반응 강도 |
| 5. Winner's curse | 많은 변형 시도 후 CV 최고 선택 시 낙관 편향 |

---

## 8. Step 1에서 검증할 체크리스트
- [ ] 각 파일 행·열 수, 결측치 (§3 수치 대조)
- [ ] `ctl_vehicle` 행의 타깃 합 = 0 인지
- [ ] `cp_time`, `cp_dose` 값 분포
- [ ] `g-`, `c-` 값 범위/히스토그램 (정규화, 클리핑 여부)
- [ ] 타깃별 양성 수 분포, 양성 ≤ 5인 타깃 수
- [ ] `drug_id` 고유 수, 약물별 행 수 분포
- [ ] 대회 페이지: late submission 가능 여부, 노트북 제약, 클리핑 문구

---

## 출처
1. Subramanian A. et al. "A Next Generation Connectivity Map: L1000 Platform and the First 1,000,000 Profiles." *Cell* 171(6):1437–1452.e17, 2017. https://pubmed.ncbi.nlm.nih.gov/29195078/
2. Corsello S.M. et al. "Discovering the anticancer potential of non-oncology drugs by systematic viability profiling." *Nature Cancer* 1:235–248, 2020. https://pmc.ncbi.nlm.nih.gov/articles/PMC7328899 / 데이터: https://depmap.org/repurposing
3. Yu C. et al. "High-throughput identification of genotype-specific cancer vulnerabilities in mixtures of barcoded tumor cell lines." *Nature Biotechnology* 34:419–423, 2016 (PRISM 원 방법론) [서지 미확인]
4. Oliveira F. "Predicting mechanisms of action for new drugs" (대회 데이터 설명 인용 포함 보고서), 2020. https://fabio-a-oliveira.github.io/2020-11-26%20HX9_CYO_Report.html
5. Kaggle 대회 페이지 (원문 확인 실패, JS 렌더링): https://www.kaggle.com/competitions/lish-moa
6. Sechidis K., Tsoumakas G., Vlahavas I. "On the Stratification of Multi-label Data." ECML PKDD 2011 [서지 미확인]
