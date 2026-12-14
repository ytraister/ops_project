阿里云RDS数据库



通过阿里云API连接RDS进行监控



这个脚本用于通过 Python 对阿里云 RDS MySQL 实例进行只读检查，主要获取实例空间、数据库列表、各数据库数据量和索引空间，以及事件和日志信息

使用前需要准备：

- 阿里云 RAM AccessKey，并设置环境变量：
  - `ALIBABA_CLOUD_ACCESS_KEY_ID`
  - `ALIBABA_CLOUD_ACCESS_KEY_SECRET`
- RDS 实例所在地域，例如 `cn-hangzhou`
- RDS 实例 ID，例如 `rm-xxxxxxxxxxxx`
- RDS 内网或公网连接地址
- 一个具有查询权限的 MySQL 用户
- 安装相关依赖：pip install aliyun-python-sdk-core pymysql

~~~
import json
import os
import pymysql
from aliyunsdkcore.client import AcsClient
from aliyunsdkcore.request import CommonRequest

REGION_ID = "cn-hangzhou"
INSTANCE_ID = "rm-xxxxxxxxxxxx"
ENDPOINT = "rm-xxxxxxxxxxxx.mysql.rds.aliyuncs.com"

# 连接阿里云 RDS OpenAPI
client = AcsClient(
    os.environ["ALIBABA_CLOUD_ACCESS_KEY_ID"],
    os.environ["ALIBABA_CLOUD_ACCESS_KEY_SECRET"],
    REGION_ID,
)

# 使用 AccessKey 创建阿里云 API 客户端
def rds(action, **params):
    req = CommonRequest()
    req.set_domain("rds.aliyuncs.com")
    req.set_version("2014-08-15")
    req.set_action_name(action)
    req.set_method("POST")
    req.set_protocol_type("https")
    req.set_accept_format("json")
    for k, v in params.items():
        req.add_query_param(k, v)
    return json.loads(client.do_action_with_exception(req).decode("utf-8"))

# 1) 查询实例空间
usage = rds("DescribeResourceUsage", DBInstanceId=INSTANCE_ID)
print("DataSize(MB):", usage["DataSize"] / 1024 / 1024)
print("LogSize(MB):", usage["LogSize"] / 1024 / 1024)
print("DiskUsed(MB):", usage["DiskUsed"] / 1024 / 1024)

# 2) 数据库列表
dbs = rds("DescribeDatabases", DBInstanceId=INSTANCE_ID)["Databases"]["Database"]
print([d["DBName"] for d in dbs])

# 3) 每个库大小 / 索引空间
conn = pymysql.connect(
    host=ENDPOINT,
    user="report_user",
    password="your_password",
    port=3306,
    db="mysql",
    charset="utf8mb4",
)

sql = """
SELECT
    table_schema AS db_name,
    ROUND(SUM(data_length)/1024/1024, 2) AS data_mb,
    ROUND(SUM(index_length)/1024/1024, 2) AS index_mb,
    ROUND(SUM(data_length + index_length)/1024/1024, 2) AS used_mb
FROM information_schema.tables
WHERE table_schema NOT IN ('information_schema','mysql','performance_schema','sys')
GROUP BY table_schema
ORDER BY used_mb DESC;
"""

with conn.cursor(pymysql.cursors.DictCursor) as cur:
    cur.execute(sql)
    rows = cur.fetchall()

data_mb = usage["DataSize"] / 1024 / 1024
for r in rows:
    r["pct_of_instance_data"] = round(r["used_mb"] / data_mb * 100, 2)

print(rows)

# 4) 查询事件、错误日志、慢日志
events = rds(
    "DescribeEvents",
    RegionId=REGION_ID,
    StartTime="2026-09-01T00:00:00Z",
    EndTime="2026-09-08T00:00:00Z",
    PageSize=30,
    PageNumber=1,
)

err_logs = rds(
    "DescribeErrorLogs",
    DBInstanceId=INSTANCE_ID,
    StartTime="2026-09-01T00:00Z",
    EndTime="2026-09-08T00:00Z",
    PageSize=30,
    PageNumber=1,
)

slow_logs = rds(
    "DescribeSlowLogRecords",
    DBInstanceId=INSTANCE_ID,
    StartTime="2026-09-01T00:00:00Z",
    EndTime="2026-09-08T00:00:00Z",
    PageSize=30,
    PageNumber=1,
)
~~~

