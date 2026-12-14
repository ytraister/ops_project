



难点

1、函数的参数：https://liaoxuefeng.com/books/python/function/parameter/index.html

2、递归函数：https://liaoxuefeng.com/books/python/function/recursive-function/index.html

3、生成器：https://liaoxuefeng.com/books/python/advanced/generator/index.html

4、高阶reduce：https://liaoxuefeng.com/books/python/functional/higher-order-function/map-reduce/index.html

5、高阶filter：https://liaoxuefeng.com/books/python/functional/higher-order-function/filter/index.html



实践案例：
1、写一个脚本统计 Nginx 日志中访问量最高的 IP

2、编写一个自动备份特定目录并清理 7 天前旧备份的工具

3、钉钉告警增强：编写一个中间件，接收 Prometheus 告警，查询资产管理系统（CMDB）获取负责人，再转发给对应的人

4、Jenkins 联动：利用 python-jenkins 库，自动触发构建任务或获取构建结果生成日报

5、通过 Python 脚本精细化控制容器启停、镜像扫描

6、编写一个 Prometheus 自定义 Exporter，采集一些特殊的业务指标

7、学会python可以模拟发送钉钉告警







~~~python
# Python脚本每 5 分钟探测一次 Grafana 看板是否返回 404：
import requests

# 替换为你具体的看板 API 地址
GRAFANA_API = "http://192.168.2.101:3000/api/dashboards/uid/d492e9ed-7c6d-463f-9d27-47c2b18da803"
HEADERS = {"Authorization": "Bearer 你的API_KEY"}

def check_grafana():
    try:
        response = requests.get(GRAFANA_API, headers=HEADERS, timeout=5)
        if response.status_code == 200:
            print("看板正常运行")
        else:
            print(f"告警！看板异常，状态码: {response.status_code}")
    except Exception as e:
        print(f"连接失败: {e}")

if __name__ == "__main__":
    check_grafana()
~~~



~~~python
# 模拟发送钉钉告警
import requests
import json

# 钉钉中间件地址
url = "http://localhost:8060/dingtalk/webhook/send"

# 模拟一条凌晨 2 点的 GitLab IO 告警数据
mock_alert = {
    "alerts": [
        {
            "labels": {
                "alertname": "磁盘读速率过高",
                "instance": "192.168.2.100:9100",
                "app_type": "gitlab",
                "severity": "warning"
            },
            "annotations": {
                "description": "测试过滤逻辑",
                "value": "150 MB/s"
            },
            "startsAt": "2026-02-04T02:15:00Z" # 这里的 02 点会触发过滤
        }
    ]
}

response = requests.post(url, json=mock_alert)
print(f"状态码: {response.status_code}") 
# 如果逻辑正确，状态码应为 200，但钉钉群里不应该有消息。
~~~

