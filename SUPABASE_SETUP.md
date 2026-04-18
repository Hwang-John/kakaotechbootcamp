# Supabase Setup Guide

이 프로젝트는 이제 Firebase 대신 Supabase를 사용합니다.
처음부터 그대로 따라 하면 됩니다.

## 1. 프로젝트 만들기

1. Supabase 대시보드에서 `New project`를 누릅니다.
2. `Organization`을 선택합니다.
3. 아래 값을 입력합니다.
   - `Name`: 원하는 프로젝트 이름
   - `Database Password`: 강한 비밀번호
   - `Region`: 한국과 가까운 지역이면 무난합니다
4. `Create new project`를 누릅니다.
5. 프로젝트 생성이 끝날 때까지 기다립니다.

## 2. SQL 실행하기

1. 왼쪽 메뉴에서 `SQL Editor`로 이동합니다.
2. `New query`를 누릅니다.
3. 프로젝트의 [supabase-schema.sql](c:\Users\goorm\kakaotechbootcamp-networkingday-investment\supabase-schema.sql) 내용을 전부 붙여넣습니다.
4. `Run`을 누릅니다.
5. 에러 없이 끝나면 테이블과 함수 생성이 완료된 것입니다.

생성되는 주요 항목:

- `users`
- `teams`
- `investments`
- `settings`
- `process_investment()`
- `delete_team_with_refund()`
- `reset_all_data()`

## 3. API 키 찾기

1. 왼쪽 메뉴에서 `Project Settings`
2. `API`
3. 아래 두 값을 복사합니다.
   - `Project URL`
   - `anon public`

## 4. 프로젝트 코드에 키 넣기

1. [supabase.js](c:\Users\goorm\kakaotechbootcamp-networkingday-investment\supabase.js:3)를 엽니다.
2. 아래 두 줄을 실제 값으로 바꿉니다.

```js
const supabaseUrl = "https://YOUR_PROJECT_ID.supabase.co";
const supabaseAnonKey = "YOUR_SUPABASE_ANON_KEY";
```

예시:

```js
const supabaseUrl = "https://abcxyz123.supabase.co";
const supabaseAnonKey = "eyJhbGciOiJI...";
```

## 5. 관리자 비밀번호 해시 만들기

관리자 페이지는 평문 비밀번호를 저장하지 않고 SHA-256 해시를 저장합니다.

PowerShell에서 아래 명령으로 해시를 만들 수 있습니다.

```powershell
$text = "원하는관리자비밀번호"
$bytes = [System.Text.Encoding]::UTF8.GetBytes($text)
$hash = [System.Security.Cryptography.SHA256]::Create().ComputeHash($bytes)
-join ($hash | ForEach-Object { $_.ToString("x2") })
```

출력된 긴 문자열을 복사해 둡니다.

## 6. 관리자 설정 넣기

1. 다시 Supabase `SQL Editor`로 이동합니다.
2. 아래 SQL을 실행합니다.
3. `YOUR_HASH` 부분만 방금 만든 해시로 바꿉니다.

```sql
update public.settings
set value = jsonb_build_object(
  'passwordHash', 'YOUR_HASH',
  'adminPageUrl', 'mgmt-x7k9f2.html'
)
where key = 'admin';
```

## 7. 로컬 실행

PowerShell에서 프로젝트 폴더 기준:

```powershell
python -m http.server 8080
```

브라우저에서 아래 주소를 엽니다.

- `http://localhost:8080/index.html`
- `http://localhost:8080/admin-gate.html`

## 8. 정상 동작 체크

아래 순서대로 확인하면 됩니다.

1. `admin-gate.html`에서 관리자 비밀번호로 로그인
2. 관리자 페이지에서 팀 2개 이상 생성
3. `index.html`에서 팀 이름으로 로그인
4. 팀 목록이 보이는지 확인
5. 한 팀에 투자
6. 메인으로 돌아가서 잔액 감소 확인
7. 관리자 페이지에서 팀별 투자금 반영 확인

## 9. 자주 발생하는 문제

### `관리자 설정이 없습니다`

- `supabase-schema.sql`이 제대로 실행되지 않았거나
- `settings` 테이블의 `admin` row가 없을 때 발생합니다

확인 SQL:

```sql
select * from public.settings;
```

### `투자 상태를 불러올 수 없음`

- `settings` 테이블의 `investment` row가 없을 수 있습니다

확인 SQL:

```sql
select * from public.settings where key = 'investment';
```

### `Failed to fetch` 또는 CORS처럼 보이는 오류

- `supabase.js`의 URL 또는 anon key가 잘못됐을 가능성이 큽니다
- `Project Settings -> API` 값과 정확히 일치하는지 확인합니다

### 실시간 반영이 안 됨

- `supabase-schema.sql`이 끝까지 실행되지 않았을 수 있습니다
- SQL 마지막의 `supabase_realtime` publication 추가 구문까지 실행됐는지 확인합니다

## 10. 현재 코드에서 바뀐 파일

- [supabase.js](c:\Users\goorm\kakaotechbootcamp-networkingday-investment\supabase.js:1)
- [supabase-schema.sql](c:\Users\goorm\kakaotechbootcamp-networkingday-investment\supabase-schema.sql:1)
- [index.html](c:\Users\goorm\kakaotechbootcamp-networkingday-investment\index.html:66)
- [team.html](c:\Users\goorm\kakaotechbootcamp-networkingday-investment\team.html:46)
- [admin-gate.html](c:\Users\goorm\kakaotechbootcamp-networkingday-investment\admin-gate.html:24)
- [mgmt-x7k9f2.html](c:\Users\goorm\kakaotechbootcamp-networkingday-investment\mgmt-x7k9f2.html:60)

## 11. 네가 지금 해야 하는 일만 요약

1. Supabase에서 새 프로젝트 생성
2. `SQL Editor`에서 `supabase-schema.sql` 실행
3. `Project Settings -> API`에서 URL, anon key 복사
4. `supabase.js`에 붙여넣기
5. PowerShell로 관리자 비밀번호 SHA-256 해시 생성
6. `settings.admin.passwordHash` 업데이트 SQL 실행
7. `python -m http.server 8080`으로 실행 후 테스트
