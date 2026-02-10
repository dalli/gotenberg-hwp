## gotenberg-hwp 컨테이너 이미지 사용법 정리

### 이미지가 하는 일

[Dockerfile](./Dockerfile)은 공식 Gotenberg 이미지 위에 **HWP/HWPX 변환 기능**을 추가한 커스텀 이미지입니다. 두 가지를 패치합니다:

1. **Gotenberg 소스코드 패치** — `.hwpx` 확장자를 LibreOffice 라우트 허용 목록에 추가 (`.hwp`는 기본 지원, `.hwpx`는 미지원이라 소스에서 빌드)
2. **H2Orestart LibreOffice 확장** — [H2Orestart](https://github.com/ebandal/H2Orestart) OXT 플러그인을 설치하여 LibreOffice가 HWP/HWPX 파일을 읽을 수 있게 함

---

---

### 빌드 & 실행

`Makefile`을 사용하여 간편하게 빌드하고 실행할 수 있습니다.

#### Makefile을 이용한 빌드

```bash
# 이미지 빌드 (skcha/gotenberg-hwp:8.26.0-0.7.10)
make build

# 이미지 레지스트리 푸시
make push
```

#### 단독 실행

```bash
# 실행
docker run -d -p 3100:3000 --name gotenberg skcha/gotenberg-hwp:8.26.0-0.7.10 \
  gotenberg --api-timeout=120s
```

---

### API 호출 방법

Gotenberg의 **LibreOffice 변환 엔드포인트** 하나만 사용합니다:

```
POST /forms/libreoffice/convert
Content-Type: multipart/form-data
```

#### curl 예시

```bash
# HWP → PDF
curl -X POST http://localhost:3100/forms/libreoffice/convert \
  --form "files=@document.hwp" \
  -o output.pdf

# HWPX → PDF
curl -X POST http://localhost:3100/forms/libreoffice/convert \
  --form "files=@document.hwpx" \
  -o output.pdf

# DOCX → PDF (일반 오피스 문서도 동일)
curl -X POST http://localhost:3100/forms/libreoffice/convert \
  --form "files=@report.docx" \
  -o output.pdf
```

---

### 백엔드 연동 구조

백엔드 클라이언트에서 다음과 같이 사용됩니다:

```python
# 지원 MIME 타입 (HWP 관련 6개 포함)
"application/x-hwp"           # .hwp
"application/x-hwpx"          # .hwpx
"application/hwp"             # .hwp (대체)
"application/hwpx"            # .hwpx (대체)
"application/haansofthwp"     # .hwp (한컴 공식)
"application/haansofthwpx"    # .hwpx (한컴 공식)
```

호출 흐름:

```
파일 업로드 → is_convertible(content_type) 체크
  → True이면 convert_to_pdf(file_bytes, content_type) 호출
    → POST http://gotenberg:3000/forms/libreoffice/convert
    → PDF bytes 반환
```

---

### 빌드 인자(ARG) 커스터마이징

| ARG                   | 기본값            | 설명                     |
| --------------------- | ----------------- | ------------------------ |
| `GOTENBERG_VERSION` | `v8.26.0`       | Gotenberg 소스 태그      |
| `H2O_VERSION`       | `v0.7.10`       | H2Orestart 플러그인 버전 |
| `H2O_SHA256`        | `06509458e7...` | OXT 파일 무결성 체크섬   |

버전 변경 시 `Makefile`의 변수를 직접 수정하거나 명령어로 전달할 수 있습니다:

```bash
make build GOTENBERG_VERSION=8.27.0
```

---

### 주의사항

* **빌드 시간** : Go 소스 빌드가 포함되어 첫 빌드에 수 분 소요 (이후 Docker 레이어 캐시)
* **메모리** : LibreOffice 변환은 메모리를 많이 사용하므로 `mem_limit: 512m` 설정됨
* **타임아웃** : 대용량 HWP(수십 MB)는 변환에 시간이 걸려 `--api-timeout=120s` 설정
* **HWPX 패치 이유** : Gotenberg v8.26.0은 `.hwp`만 기본 허용하고 `.hwpx`는 허용 목록에 없어서 소스코드 패치가 필요
