-- XXL-JOB v2.4.2 初始化脚本（GaussDB / PostgreSQL 协议）
-- 目标版本：GaussDB V2.0-10.0.0（内核 V2.0-507.0.0）
--
-- 前置条件：请使用具备 CREATEDB 权限的账号执行；建议通过 gsql 执行本文件。
-- 说明：强烈建议使用 DBCOMPATIBILITY='PG' 的库；A（Oracle）兼容模式下
--       空串 '' 会被当成 NULL，且 varchar(n) 按字节计长，行为与 MySQL/PG 不同。
-- 若使用 DBeaver/JDBC 等不支持 \connect 的客户端，请先手工创建库并连接到 xxl_job，
-- 再执行本文件中 CREATE DATABASE 之后的建表语句。
--
-- 连接示例（gsjdbc4.jar，PostgreSQL 协议）：
--   jdbc:postgresql://host:port/xxl_job?currentSchema=xxl_job&prepareThreshold=5
--   driver: org.postgresql.Driver

CREATE DATABASE IF NOT EXISTS xxl_job DBCOMPATIBILITY = 'PG';
\connect xxl_job

CREATE SCHEMA IF NOT EXISTS xxl_job;
SET search_path TO xxl_job;

-- 显式序列：有种子数据（id=1）的表从 2 开始；其余表从 1 开始。
CREATE SEQUENCE xxl_job_info_id_seq START WITH 2 INCREMENT BY 1 NO CYCLE;
CREATE SEQUENCE xxl_job_log_id_seq START WITH 1 INCREMENT BY 1 NO CYCLE;
CREATE SEQUENCE xxl_job_log_report_id_seq START WITH 1 INCREMENT BY 1 NO CYCLE;
CREATE SEQUENCE xxl_job_logglue_id_seq START WITH 1 INCREMENT BY 1 NO CYCLE;
CREATE SEQUENCE xxl_job_registry_id_seq START WITH 1 INCREMENT BY 1 NO CYCLE;
CREATE SEQUENCE xxl_job_group_id_seq START WITH 2 INCREMENT BY 1 NO CYCLE;
CREATE SEQUENCE xxl_job_user_id_seq START WITH 2 INCREMENT BY 1 NO CYCLE;

CREATE TABLE xxl_job_info (
  id integer NOT NULL DEFAULT nextval('xxl_job_info_id_seq'),
  job_group integer NOT NULL,
  job_desc varchar(1024) NOT NULL,
  add_time timestamp NULL,
  update_time timestamp NULL,
  author varchar(256) NULL,
  alarm_email varchar(1024) NULL,
  schedule_type varchar(128) NOT NULL DEFAULT 'NONE',
  schedule_conf varchar(512) NULL,
  misfire_strategy varchar(128) NOT NULL DEFAULT 'DO_NOTHING',
  executor_route_strategy varchar(128) NULL,
  executor_handler varchar(512) NULL,
  executor_param text NULL,
  executor_block_strategy varchar(128) NULL,
  executor_timeout integer NOT NULL DEFAULT 0,
  executor_fail_retry_count integer NOT NULL DEFAULT 0,
  glue_type varchar(128) NOT NULL,
  glue_source text NULL,
  glue_remark varchar(512) NULL,
  glue_updatetime timestamp NULL,
  child_jobid varchar(1024) NULL,
  trigger_status integer NOT NULL DEFAULT 0,
  trigger_last_time bigint NOT NULL DEFAULT 0,
  trigger_next_time bigint NOT NULL DEFAULT 0,
  PRIMARY KEY (id)
);

CREATE TABLE xxl_job_log (
  id bigint NOT NULL DEFAULT nextval('xxl_job_log_id_seq'),
  job_group integer NOT NULL,
  job_id integer NOT NULL,
  executor_address varchar(512) NULL,
  executor_handler varchar(512) NULL,
  executor_param text NULL,
  executor_sharding_param varchar(128) NULL,
  executor_fail_retry_count integer NOT NULL DEFAULT 0,
  trigger_time timestamp NULL,
  trigger_code integer NOT NULL DEFAULT 0,
  trigger_msg text NULL,
  handle_time timestamp NULL,
  handle_code integer NOT NULL DEFAULT 0,
  handle_msg text NULL,
  alarm_status integer NOT NULL DEFAULT 0,
  PRIMARY KEY (id)
);
CREATE INDEX i_trigger_time ON xxl_job_log (trigger_time);
CREATE INDEX i_handle_code ON xxl_job_log (handle_code);

CREATE TABLE xxl_job_log_report (
  id integer NOT NULL DEFAULT nextval('xxl_job_log_report_id_seq'),
  trigger_day timestamp NULL,
  running_count integer NOT NULL DEFAULT 0,
  suc_count integer NOT NULL DEFAULT 0,
  fail_count integer NOT NULL DEFAULT 0,
  update_time timestamp NULL,
  PRIMARY KEY (id)
);
CREATE UNIQUE INDEX i_trigger_day ON xxl_job_log_report (trigger_day);

CREATE TABLE xxl_job_logglue (
  id integer NOT NULL DEFAULT nextval('xxl_job_logglue_id_seq'),
  job_id integer NOT NULL,
  glue_type varchar(128) NULL,
  glue_source text NULL,
  glue_remark varchar(512) NOT NULL,
  add_time timestamp NULL,
  update_time timestamp NULL,
  PRIMARY KEY (id)
);

CREATE TABLE xxl_job_registry (
  id integer NOT NULL DEFAULT nextval('xxl_job_registry_id_seq'),
  registry_group varchar(128) NOT NULL,
  registry_key varchar(512) NOT NULL,
  registry_value varchar(512) NOT NULL,
  update_time timestamp NULL,
  PRIMARY KEY (id)
);
-- 2.4.2 升级特别要求：registry 必须使用联合唯一索引，避免执行器重复注册。
CREATE UNIQUE INDEX uk_group_key_value ON xxl_job_registry (registry_group, registry_key, registry_value);

CREATE TABLE xxl_job_group (
  id integer NOT NULL DEFAULT nextval('xxl_job_group_id_seq'),
  app_name varchar(256) NOT NULL,
  title varchar(128) NOT NULL,
  address_type integer NOT NULL DEFAULT 0,
  address_list text NULL,
  update_time timestamp NULL,
  PRIMARY KEY (id)
);

CREATE TABLE xxl_job_user (
  id integer NOT NULL DEFAULT nextval('xxl_job_user_id_seq'),
  username varchar(128) NOT NULL,
  password varchar(128) NOT NULL,
  role integer NOT NULL,
  permission text NULL,
  PRIMARY KEY (id)
);
CREATE UNIQUE INDEX i_username ON xxl_job_user (username);

CREATE TABLE xxl_job_lock (
  lock_name varchar(128) NOT NULL,
  PRIMARY KEY (lock_name)
);

INSERT INTO xxl_job_group (id, app_name, title, address_type, address_list, update_time)
VALUES (1, 'xxl-job-executor-sample', '示例执行器', 0, NULL, '2018-11-03 22:21:31');

INSERT INTO xxl_job_info (
  id, job_group, job_desc, add_time, update_time, author, alarm_email,
  schedule_type, schedule_conf, misfire_strategy, executor_route_strategy,
  executor_handler, executor_param, executor_block_strategy, executor_timeout,
  executor_fail_retry_count, glue_type, glue_source, glue_remark, glue_updatetime, child_jobid
) VALUES (
  1, 1, '测试任务1', '2018-11-03 22:21:31', '2018-11-03 22:21:31', 'XXL', '',
  'CRON', '0 0 0 * * ? *', 'DO_NOTHING', 'FIRST',
  'demoJobHandler', '', 'SERIAL_EXECUTION', 0,
  0, 'BEAN', '', 'GLUE代码初始化', '2018-11-03 22:21:31', ''
);

INSERT INTO xxl_job_user (id, username, password, role, permission)
VALUES (1, 'admin', 'e10adc3949ba59abbe56e057f20f883e', 1, NULL);

INSERT INTO xxl_job_lock (lock_name) VALUES ('schedule_lock');

COMMIT;
