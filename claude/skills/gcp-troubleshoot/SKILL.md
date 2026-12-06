---
name: gcp-troubleshoot
description: Use this skill when investigating Google Cloud errors — Cloud Run services or jobs failing to start, Cloud SQL connection failures, permission denied / IAM errors, VPC Service Controls violations, or terraform plan/apply errors on GCP — especially when the user pastes gcloud, Cloud Logging, or Terraform output and asks why it fails or how to fix it.
---

# gcp-troubleshoot

GCP のエラーを、読み取り専用の調査で原因を特定してから直す。

## 原則

- 調査は読み取り系のコマンド（`describe`、`list`、`gcloud logging read`、`get-iam-policy`）だけで行う。リソースの作成・変更・削除、`terraform apply`、ジョブの実行は、ユーザーの指示がない限り行わない。
- 名前に `prod` / `prd` / `production` を含むプロジェクトやリソースは特に慎重に扱い、変更前に必ず確認する。
- 推測で直さず、根拠となるログの行・設定値を示してから修正する。

## 1. 前提を確認する

- エラー文やコードから、プロジェクト ID・リージョン・リソース名・実行しているサービスアカウントを特定する。不明なら `gcloud config list` と、Terraform の変数・tfvars を確認する。
- `gcloud auth list` で認証を確認する。期限切れや権限不足で調べられない場合は、ユーザーに `! gcloud auth login`（ADC が必要なら `! gcloud auth application-default login`）の実行を頼むか、ユーザーが実行して結果を貼るコマンドを示す。

## 2. 症状別の調べ方

### Cloud Run サービスが起動しない・エラーを返す

```sh
gcloud run services describe <SERVICE> --region <REGION> --project <PROJECT>
gcloud run revisions list --service <SERVICE> --region <REGION> --project <PROJECT>
gcloud logging read 'resource.type="cloud_run_revision" AND resource.labels.service_name="<SERVICE>" AND severity>=WARNING' \
  --project <PROJECT> --freshness=1h --limit=50 --format=json
```

起動失敗は、コンテナのポート（`PORT`）、環境変数・シークレットの参照、起動時の DB 接続、イメージのアーキテクチャから確認する。

### Cloud Run Jobs が失敗する

```sh
gcloud run jobs executions list --job <JOB> --region <REGION> --project <PROJECT> --limit=5
gcloud run jobs executions describe <EXECUTION> --region <REGION> --project <PROJECT>
gcloud logging read 'resource.type="cloud_run_job" AND resource.labels.job_name="<JOB>" AND labels."run.googleapis.com/execution_name"="<EXECUTION>"' \
  --project <PROJECT> --limit=100 --format=json
```

### Cloud SQL に接続できない

- 接続方式（Cloud SQL コネクタ / Auth Proxy、Private IP、PSC）と、実行するサービスアカウントの `roles/cloudsql.client`（IAM 認証なら `roles/cloudsql.instanceUser`）を確認する。
- `gcloud sql instances describe <INSTANCE> --project <PROJECT>` で IP 構成・PSC の設定を確認する。PSC の場合は DNS（マネージドゾーン）とエンドポイントも確認する。

### 権限エラー（PERMISSION_DENIED / 403）

```sh
gcloud projects get-iam-policy <PROJECT> --flatten="bindings[].members" \
  --filter="bindings.members:<SERVICE_ACCOUNT>" --format="table(bindings.role)"
```

監査ログ（`protoPayload.status`、`protoPayload.authenticationInfo`、`protoPayload.methodName`）から、誰が・どの API で・何の権限が足りないかを特定する。リソース単位の IAM（Cloud Run・GCS・Secret Manager など）も確認する。

### VPC Service Controls 違反

```sh
gcloud logging read 'protoPayload.metadata.@type="type.googleapis.com/google.cloud.audit.VpcServiceControlAuditMetadata"' \
  --project <PROJECT> --freshness=1h --limit=20 --format=json
gcloud access-context-manager perimeters describe <PERIMETER> --policy <POLICY_ID>
```

`violationReason`、`ingressViolations` / `egressViolations`、呼び出し元の ID とサービスから、追加すべき ingress / egress ルールやアクセスレベルを特定する。

### Terraform の plan / apply のエラー

- エラーの出たリソースのアドレスと、プロバイダの API エラー（`googleapi: Error 4xx`）を読む。
- plan に意図しない削除・置き換え（`destroy` / `-/+`）がある場合は、原因（属性の変更で再作成が必要、`moved` / `import` の不足、`for_each` のキー変更）を特定し、`lifecycle` や `moved` ブロックで避けられるか検討する。
- `terraform apply` はユーザーが実行する。必要なら plan を確認するためのコマンドを示す。

## 3. 報告

- 原因（根拠となるログ・設定値つき）、修正内容、ユーザーが実行する必要のあるコマンドを分けて書く。
- コードやインフラ定義を直した場合は、反映の手順（apply、デプロイ、ジョブの再実行）と、直ったことを確かめる方法を示す。
