FROM apache/spark:3.5.3 AS spark-dist

FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
    openjdk-8-jdk \
    openssh-server \
    openssh-client \
    curl \
    lbzip2 \
    iputils-ping \
    procps \
    sudo \
    python3 \
    python3-pip \
    ca-certificates \
    && rm -rf /var/lib/apt/lists/*

RUN pip3 install --no-cache-dir pandas matplotlib numpy

ENV JAVA_HOME=/usr/lib/jvm/java-8-openjdk-amd64
ENV HADOOP_HOME=/usr/local/hadoop
ENV HADOOP_COMMON_HOME=/usr/local/hadoop
ENV HADOOP_CONF_DIR=/usr/local/hadoop/etc/hadoop
ENV HADOOP_HDFS_HOME=/usr/local/hadoop
ENV HADOOP_MAPRED_HOME=/usr/local/hadoop
ENV HADOOP_YARN_HOME=/usr/local/hadoop
ENV PIG_HOME=/home/hadoopuser/pig-0.17.0
ENV PIG_CLASSPATH=/usr/local/hadoop/etc/hadoop
ENV PIG_OPTS="-Xmx1024m"
ENV SPARK_HOME=/home/hadoopuser/spark-3.5.3
ENV PYSPARK_PYTHON=python3
ENV PYSPARK_DRIVER_PYTHON=python3
ENV PDSH_RCMD_TYPE=ssh
ENV PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/usr/lib/jvm/java-8-openjdk-amd64/bin:/usr/local/hadoop/bin:/usr/local/hadoop/sbin:/home/hadoopuser/pig-0.17.0/bin:/home/hadoopuser/spark-3.5.3/bin:/home/hadoopuser/spark-3.5.3/sbin

RUN ln -sf /usr/lib/jvm/java-8-openjdk-amd64/bin/jps /usr/local/bin/jps

RUN useradd -m -s /bin/bash hadoopuser && \
    echo "hadoopuser:hadoop" | chpasswd && \
    echo "hadoopuser ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers

RUN (curl -fSL --retry 3 https://dlcdn.apache.org/hadoop/common/hadoop-3.3.6/hadoop-3.3.6.tar.gz -o /tmp/hadoop.tar.gz \
     || curl -fSL --retry 3 https://archive.apache.org/dist/hadoop/common/hadoop-3.3.6/hadoop-3.3.6.tar.gz -o /tmp/hadoop.tar.gz) && \
    tar -xzf /tmp/hadoop.tar.gz -C /usr/local && \
    mv /usr/local/hadoop-3.3.6 /usr/local/hadoop && \
    rm -f /tmp/hadoop.tar.gz

RUN (curl -fSL --retry 3 https://dlcdn.apache.org/pig/pig-0.17.0/pig-0.17.0.tar.gz -o /tmp/pig.tar.gz \
     || curl -fSL --retry 3 https://archive.apache.org/dist/pig/pig-0.17.0/pig-0.17.0.tar.gz -o /tmp/pig.tar.gz) && \
    tar -xzf /tmp/pig.tar.gz -C /home/hadoopuser && \
    rm -f /tmp/pig.tar.gz

COPY --from=spark-dist /opt/spark /home/hadoopuser/spark-3.5.3

RUN mkdir -p /var/run/sshd /home/hadoopuser/.ssh /home/hadoopuser/Desktop && \
    sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication no/' /etc/ssh/sshd_config && \
    sed -i 's/^#\?PubkeyAuthentication.*/PubkeyAuthentication yes/' /etc/ssh/sshd_config && \
    ssh-keygen -t rsa -P "" -f /home/hadoopuser/.ssh/id_rsa && \
    cp /home/hadoopuser/.ssh/id_rsa.pub /home/hadoopuser/.ssh/authorized_keys && \
    printf "Host *\n    StrictHostKeyChecking no\n    UserKnownHostsFile /dev/null\n    LogLevel ERROR\n" > /home/hadoopuser/.ssh/config && \
    chmod 700 /home/hadoopuser/.ssh && \
    chmod 600 /home/hadoopuser/.ssh/id_rsa /home/hadoopuser/.ssh/authorized_keys /home/hadoopuser/.ssh/config

RUN printf '\nexport JAVA_HOME=/usr/lib/jvm/java-8-openjdk-amd64\nexport HADOOP_HOME=/usr/local/hadoop\nexport HADOOP_CONF_DIR=$HADOOP_HOME/etc/hadoop\nexport PIG_HOME=/home/hadoopuser/pig-0.17.0\nexport PIG_CLASSPATH=$HADOOP_CONF_DIR\nexport SPARK_HOME=/home/hadoopuser/spark-3.5.3\nexport PATH=$PATH:$JAVA_HOME/bin:$HADOOP_HOME/bin:$HADOOP_HOME/sbin:$PIG_HOME/bin:$SPARK_HOME/bin\n' >> /home/hadoopuser/.bashrc && \
    printf '\nexport JAVA_HOME=/usr/lib/jvm/java-8-openjdk-amd64\nexport HADOOP_HOME=/usr/local/hadoop\n' >> /usr/local/hadoop/etc/hadoop/hadoop-env.sh

COPY configs/core-site.xml /usr/local/hadoop/etc/hadoop/core-site.xml
COPY configs/hdfs-site.xml /usr/local/hadoop/etc/hadoop/hdfs-site.xml
COPY configs/yarn-site.xml /usr/local/hadoop/etc/hadoop/yarn-site.xml
COPY configs/mapred-site.xml /usr/local/hadoop/etc/hadoop/mapred-site.xml
COPY configs/workers /usr/local/hadoop/etc/hadoop/workers

RUN mkdir -p /usr/local/hadoop/data/nameNode /usr/local/hadoop/data/dataNode /usr/local/hadoop/data/tmp /usr/local/hadoop/logs && \
    chown -R hadoopuser:hadoopuser /usr/local/hadoop /home/hadoopuser && \
    chmod -R g+rwx /usr/local/hadoop

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 22 9000 9870 8088 10020 19888 4040

ENTRYPOINT ["/entrypoint.sh"]
