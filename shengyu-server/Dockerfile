## Eclipse Temurin 25 JRE (aligned with Java 25 & Spring Boot 4)
FROM eclipse-temurin:25-jre

## 创建目录，并使用它作为工作目录
RUN mkdir -p /shengyu-server
WORKDIR /shengyu-server
## 将后端项目的 Jar 文件，复制到镜像中
COPY ./target/shengyu-server.jar app.jar

## 设置 TZ 时区
ENV TZ=Asia/Shanghai
## 设置 JAVA_OPTS 环境变量，可通过 docker run -e "JAVA_OPTS=" 进行覆盖
ENV JAVA_OPTS="-Xms512m -Xmx1024m -Djava.security.egd=file:/dev/./urandom"

## 应用参数
ENV ARGS=""

## 暴露 HTTP API 与 IM Netty WebSocket 端口
EXPOSE 48080 9000

## 启动后端项目
CMD java ${JAVA_OPTS} -jar app.jar $ARGS
