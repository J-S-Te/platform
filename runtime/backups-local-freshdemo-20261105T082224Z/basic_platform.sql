-- MySQL dump 10.13  Distrib 8.4.13, for Linux (aarch64)
--
-- Host: localhost    Database: basic_platform
-- ------------------------------------------------------
-- Server version	8.4.13

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

--
-- Current Database: `basic_platform`
--

CREATE DATABASE /*!32312 IF NOT EXISTS*/ `basic_platform` /*!40100 DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci */ /*!80016 DEFAULT ENCRYPTION='N' */;

USE `basic_platform`;

--
-- Table structure for table `async_job`
--

DROP TABLE IF EXISTS `async_job`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `async_job` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `public_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `parent_job_id` bigint unsigned DEFAULT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `application_idempotency_scope` varchar(26) CHARACTER SET ascii COLLATE ascii_bin GENERATED ALWAYS AS (ifnull(`application_id`,_ascii'')) STORED,
  `job_type` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `aggregate_type` varchar(64) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `aggregate_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `idempotency_key` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `payload` json NOT NULL,
  `request_hash` binary(32) DEFAULT NULL,
  `request_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `trace_id` char(32) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `correlation_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `business_ref` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `status` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `priority` int NOT NULL DEFAULT '100',
  `available_at` datetime(3) NOT NULL,
  `locked_by` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `locked_at` datetime(3) DEFAULT NULL,
  `last_attempt_at` datetime(3) DEFAULT NULL,
  `attempts` int unsigned NOT NULL DEFAULT '0',
  `retry_count` int unsigned NOT NULL DEFAULT '0',
  `max_attempts` int unsigned NOT NULL DEFAULT '3',
  `last_error_code` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `last_error_message` varchar(1000) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `result_file_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `created_at` datetime(3) NOT NULL,
  `completed_at` datetime(3) DEFAULT NULL,
  `last_succeeded_at` datetime(3) DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_async_job_public_id` (`public_id`),
  UNIQUE KEY `uk_async_job_idempotency` (`tenant_id`,`application_idempotency_scope`,`job_type`,`idempotency_key`),
  KEY `idx_job_poll` (`status`,`available_at`,`priority`,`id`),
  KEY `idx_job_lock` (`status`,`locked_at`),
  KEY `idx_job_aggregate` (`aggregate_type`,`aggregate_id`),
  KEY `fk_async_job_application` (`application_id`),
  KEY `idx_async_job_result_file` (`result_file_id`),
  KEY `idx_async_job_parent` (`parent_job_id`),
  KEY `idx_async_job_last_success` (`last_succeeded_at`),
  KEY `idx_async_job_correlation` (`correlation_id`,`created_at`),
  CONSTRAINT `fk_async_job_application` FOREIGN KEY (`application_id`) REFERENCES `platform_application` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_async_job_parent` FOREIGN KEY (`parent_job_id`) REFERENCES `async_job` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_async_job_result_file` FOREIGN KEY (`result_file_id`) REFERENCES `file_object` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_async_job_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `async_job`
--

LOCK TABLES `async_job` WRITE;
/*!40000 ALTER TABLE `async_job` DISABLE KEYS */;
/*!40000 ALTER TABLE `async_job` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `audit_archive`
--

DROP TABLE IF EXISTS `audit_archive`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `audit_archive` (
  `archive_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `storage_relative_path` varchar(1000) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `media_type` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL,
  `sha256` binary(32) NOT NULL,
  `event_count` bigint unsigned NOT NULL,
  `occurred_from` datetime(3) NOT NULL,
  `occurred_to` datetime(3) NOT NULL,
  `created_at` datetime(3) NOT NULL,
  PRIMARY KEY (`archive_id`),
  UNIQUE KEY `uk_audit_archive_storage_path` (`storage_relative_path`),
  KEY `idx_audit_archive_tenant_application_created` (`tenant_id`,`application_id`,`created_at`),
  KEY `fk_audit_archive_application` (`application_id`),
  CONSTRAINT `fk_audit_archive_application` FOREIGN KEY (`application_id`) REFERENCES `platform_application` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_audit_archive_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `audit_archive`
--

LOCK TABLES `audit_archive` WRITE;
/*!40000 ALTER TABLE `audit_archive` DISABLE KEYS */;
/*!40000 ALTER TABLE `audit_archive` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `audit_archive_item`
--

DROP TABLE IF EXISTS `audit_archive_item`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `audit_archive_item` (
  `archive_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `audit_row_id` bigint unsigned NOT NULL,
  `occurred_month` int unsigned NOT NULL,
  `purged_at` datetime(3) DEFAULT NULL,
  PRIMARY KEY (`archive_id`,`audit_row_id`,`occurred_month`),
  KEY `idx_audit_archive_item_pending_purge` (`archive_id`,`purged_at`,`audit_row_id`),
  CONSTRAINT `fk_audit_archive_item_archive` FOREIGN KEY (`archive_id`) REFERENCES `audit_archive` (`archive_id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `audit_archive_item`
--

LOCK TABLES `audit_archive_item` WRITE;
/*!40000 ALTER TABLE `audit_archive_item` DISABLE KEYS */;
/*!40000 ALTER TABLE `audit_archive_item` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `audit_dead_letter`
--

DROP TABLE IF EXISTS `audit_dead_letter`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `audit_dead_letter` (
  `dead_letter_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_code` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `environment_code` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `event_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `status` varchar(16) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `payload` mediumblob NOT NULL,
  `last_error_code` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `last_error_message` varchar(1000) COLLATE utf8mb4_unicode_ci NOT NULL,
  `attempts` int unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `updated_at` datetime(3) NOT NULL,
  `replayed_at` datetime(3) DEFAULT NULL,
  PRIMARY KEY (`dead_letter_id`),
  KEY `idx_audit_dead_letter_tenant_status_created` (`tenant_id`,`status`,`created_at`),
  KEY `idx_audit_dead_letter_tenant_application_status` (`tenant_id`,`application_code`,`status`,`created_at`),
  KEY `idx_audit_dead_letter_tenant_event` (`tenant_id`,`event_id`),
  CONSTRAINT `fk_audit_dead_letter_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `audit_dead_letter`
--

LOCK TABLES `audit_dead_letter` WRITE;
/*!40000 ALTER TABLE `audit_dead_letter` DISABLE KEYS */;
/*!40000 ALTER TABLE `audit_dead_letter` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `audit_event`
--

DROP TABLE IF EXISTS `audit_event`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `audit_event` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `occurred_month` int unsigned NOT NULL,
  `event_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `environment_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `source_instance` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `event_category` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `event_type` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL,
  `occurred_at` datetime(3) NOT NULL,
  `received_at` datetime(3) NOT NULL,
  `actor_type` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `actor_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `actor_name_snapshot` varchar(128) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `session_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `client_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `action` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `resource_type` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `resource_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `resource_name_snapshot` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `business_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `request_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `trace_id` char(32) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `correlation_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `source_ip` varbinary(16) DEFAULT NULL,
  `login_ip` varbinary(16) DEFAULT NULL,
  `client_ip` varbinary(16) DEFAULT NULL,
  `ingest_peer_ip` varbinary(16) DEFAULT NULL,
  `ip_source` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT 'LEGACY_RECORD',
  `login_ip_source` varchar(32) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `user_agent` varchar(1000) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `result` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `reason_code` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `risk_level` varchar(16) COLLATE utf8mb4_unicode_ci NOT NULL,
  `classification` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `summary` varchar(1000) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `metadata` json DEFAULT NULL,
  `changes` json DEFAULT NULL,
  `payload_hash` binary(32) NOT NULL,
  `payload_hash_alg` varchar(16) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'SHA-256',
  `chain_prev_hash` binary(32) DEFAULT NULL,
  `chain_hash` binary(32) DEFAULT NULL,
  `chain_sequence` bigint unsigned DEFAULT NULL,
  PRIMARY KEY (`id`,`occurred_month`),
  KEY `idx_audit_app_time` (`application_id`,`occurred_at`,`id`),
  KEY `idx_audit_tenant_actor_time` (`tenant_id`,`actor_id`,`occurred_at`,`id`),
  KEY `idx_audit_resource_time` (`application_id`,`resource_type`,`resource_id`,`occurred_at`),
  KEY `idx_audit_trace` (`trace_id`),
  KEY `idx_audit_result_risk_time` (`result`,`risk_level`,`occurred_at`),
  KEY `idx_audit_event_correlation_occurred` (`correlation_id`,`occurred_at`),
  KEY `idx_audit_event_login_ip` (`tenant_id`,`login_ip`,`occurred_at`),
  KEY `idx_audit_event_client_ip` (`tenant_id`,`client_ip`,`occurred_at`)
) ENGINE=InnoDB AUTO_INCREMENT=10 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `audit_event`
--

LOCK TABLES `audit_event` WRITE;
/*!40000 ALTER TABLE `audit_event` DISABLE KEYS */;
INSERT INTO `audit_event` VALUES (1,202611,'01M6NCDETG58W46V3NPYT1ZBE5','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000002',NULL,'PLATFORM_AUTHORIZATION','authorization.application_catalog.synced','2026-11-05 08:15:13.233','2026-11-05 08:15:13.241','USER','01M6NCCF26PJBZBZW1T4V0XAFQ',NULL,NULL,NULL,'authorization.application_catalog.synced','authorization_catalog','01J00000000000000000000001',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'UNKNOWN','UNKNOWN',NULL,'SUCCESS',NULL,'HIGH','INTERNAL','Âü∫Á°ÄËÉΩÂäõÂπ≥Âè∞ÊéàÊùÉÁõÆÂΩïÂ∑≤ÂêåÊ≠•ÔºàÂÜÖÁΩÆÔºâ','{\"checksum\": \"sha256:707946e6805d775c83d6858b588145f1300b012707ed23484727a65ff0ee7e6d\", \"bootstrap\": true, \"source_type\": \"BUILTIN\", \"catalog_version\": \"v1-platform-builtin\", \"content_changed\": true, \"source_identifier\": \"platform:bootstrap\", \"target_application_id\": \"01J00000000000000000000001\", \"target_application_code\": \"platform\"}','[]',_binary '∞?ì¿)\–\‹h˙\À\Ï\0¿\›.\ƒ/\Ë\≈6âIyé\‡û¯hø\ƒ','SHA-256',_binary '\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0\0',_binary '\Ãn,e´Z\rxˇ\ƒ˘+™Z\“S#Ω©c\€p˚õ*\…V',1),(2,202611,'01M6NCDZ1W3BEPE25CFKQ9HYH7','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000002',NULL,'SECURITY','auth.login.session_replaced','2026-11-05 08:15:29.853','2026-11-05 08:15:29.853','USER','01M6NCCF26PJBZBZW1T4V0XAFQ','Êú¨Âú∞ÁÆ°ÁêÜÂëò','01M6NCDY78XV3JTTVWF6R6ZPNX',NULL,'auth.login.session_replaced','auth_session','01M6NCDY78XV3JTTVWF6R6ZPNX','admin',NULL,'01M6NCDYY3EFC9S1HTM45K0H39','7c18718c048bb7d42ccd1582f6201a07','01M6NCDYY3EFC9S1HTM45K0H39',_binary '¨ˇ',NULL,NULL,NULL,'UNKNOWN','UNKNOWN','curl/8.7.1','SUCCESS',NULL,'MEDIUM','INTERNAL','Áî®Êà∑ÈáçÊñ∞È™åËØÅÂè£‰ª§Âπ∂ÈÄÄÂá∫Âéü‰ºöËØùÂêéÁôªÂΩï','{\"path\": \"/api/v1/auth/login\", \"method\": \"POST\"}','[]',_binary 'ÒÇ≥ª2M9g ™{÷ñzÄ-gÜAT\ÿ-¿03T8L\Ê!','SHA-256',_binary '\Ãn,e´Z\rxˇ\ƒ˘+™Z\“S#Ω©c\€p˚õ*\…V',_binary '\ÌådNΩ\€EI|äÄÅ{^Q¿\ÙT**\ıÆA©∑\√Hû',2),(3,202611,'01M6NCE85G10D46YHGVW36RGKG','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000002',NULL,'SECURITY','auth.login.concurrent_denied','2026-11-05 08:15:39.185','2026-11-05 08:15:39.185','USER','01M6NCCF26PJBZBZW1T4V0XAFQ','Êú¨Âú∞ÁÆ°ÁêÜÂëò',NULL,NULL,'auth.login.concurrent_denied','auth_account','01M6NCCF2679YEYAY2XJYE1CCK','admin',NULL,'01M6NCE82J4Q1B66HH86VKNM0J','4c0894aea17f50d605f34affa45c1ee8','01M6NCE82J4Q1B66HH86VKNM0J',_binary '¨ˇ',NULL,NULL,NULL,'UNKNOWN','UNKNOWN','curl/8.7.1','FAILURE',NULL,'MEDIUM','INTERNAL','Ë¥¶Âè∑Â∑≤ÊúâÊúâÊïà‰ºöËØùÔºåÊãíÁªùÂÖ∂‰ªñÁªàÁ´ØÂπ∂ÂèëÁôªÂΩï','{\"path\": \"/api/v1/auth/login\", \"method\": \"POST\"}','[]',_binary ']uD\ı\ﬂ\n≤\"mãtO\◊*\≈\‹˝∞±¿åQáªΩ£*o\Ìô','SHA-256',_binary '\ÌådNΩ\€EI|äÄÅ{^Q¿\ÙT**\ıÆA©∑\√Hû',_binary 'm?\Áz‹∞ä\À\Ò\Œ|\“ƒπo\Ô)(\‡‘¢%G\√\Êµd\⁄\ıl',3),(4,202611,'01M6NCEC9P2JJPBXQZZ163BDZ5','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000002',NULL,'SECURITY','auth.login.session_replaced','2026-11-05 08:15:43.415','2026-11-05 08:15:43.415','USER','01M6NCCF26PJBZBZW1T4V0XAFQ','Êú¨Âú∞ÁÆ°ÁêÜÂëò','01M6NCEBWRK0TTNCGTASNZ0H1N',NULL,'auth.login.session_replaced','auth_session','01M6NCEBWRK0TTNCGTASNZ0H1N','admin',NULL,'01M6NCEC6RP21FTE4S6BWE7XMY','20efb5675befdd5a46d90feef975c344','01M6NCEC6RP21FTE4S6BWE7XMY',_binary '¨ˇ',NULL,NULL,NULL,'UNKNOWN','UNKNOWN','curl/8.7.1','SUCCESS',NULL,'MEDIUM','INTERNAL','Áî®Êà∑ÈáçÊñ∞È™åËØÅÂè£‰ª§Âπ∂ÈÄÄÂá∫Âéü‰ºöËØùÂêéÁôªÂΩï','{\"path\": \"/api/v1/auth/login\", \"method\": \"POST\"}','[]',_binary '=∞o†Loô¯∫\‡ÿ¥ñØ$À•a3\‘2I?æÉlä','SHA-256',_binary 'm?\Áz‹∞ä\À\Ò\Œ|\“ƒπo\Ô)(\‡‘¢%G\√\Êµd\⁄\ıl',_binary 'b£\˜á\÷rAJ∂ê=ûmIB\⁄_\˜¯\Ï@!IV©\Ìû/',4),(5,202611,'01M6NCECZ2M2MXQM9500CBQ646','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000002',NULL,'AUTHORIZATION_CHANGE','BACKCHANNEL_LOGOUT_DECISION','2026-11-05 08:15:44.098','2026-11-05 08:15:44.098','USER','01M6NCCF26PJBZBZW1T4V0XAFQ',NULL,NULL,NULL,'UPDATE','OAUTH_BACKCHANNEL_LOGOUT','01M6NCECDZ1SY0B5NAZDS8GFM5',NULL,NULL,'01M6NCECDB188CX4PJFSWX224X','89c351146755f9759dfd677c7b0cecfd','01M6NCECDB188CX4PJFSWX224X',NULL,NULL,NULL,NULL,'UNKNOWN','UNKNOWN',NULL,'SUCCESS','invalid_logout_endpoint','HIGH','INTERNAL','Êé•ÂÖ•Ë∑≥Ëøá Back-Channel Logout Á´ØÁÇπÁôªËÆ∞ÔºàÁ´ØÁÇπÊú™ÈÄöËøáÂçèËÆÆÊ†°È™åÔºâÔºöcontract_management/dev Êó†Ê≥ïÊé•Êî∂ÁôªÂá∫ÈÄöÁü•','{\"reason\": \"invalid_logout_endpoint\", \"decision\": \"SKIPPED_INVALID_ENDPOINT\", \"client_id\": \"contract_management-dev-web\", \"environment\": \"dev\", \"oauth_client_id\": \"01M6NCECDZ1SY0B5NAZDS8GFM5\", \"application_code\": \"contract_management\", \"missing_logout_uri\": true}','[]',_binary '\€\–D>õd\«≈ì\˜\\[Wﬁ≤Ä¿\ıØ\Ã˘É’±ﬂñ◊ñ\€z7','SHA-256',_binary 'b£\˜á\÷rAJ∂ê=ûmIB\⁄_\˜¯\Ï@!IV©\Ìû/',_binary '\ÓYpÉ0\»aJ≤?°\“àrõ\‘8©)J\–\0xY=ä¶!z',5),(6,202611,'platform-2400f984c0856da53215598b422bdd44','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000002',NULL,'PLATFORM','POST /api/v1/subsystem-onboarding','2026-11-05 08:15:44.469','2026-11-05 08:15:44.469','USER','01M6NCCF26PJBZBZW1T4V0XAFQ','Êú¨Âú∞ÁÆ°ÁêÜÂëò','01M6NCEBWRK0TTNCGTASNZ0H1N',NULL,'POST /api/v1/subsystem-onboarding','PLATFORM_API',NULL,NULL,NULL,'01M6NCECDB188CX4PJFSWX224X','89c351146755f9759dfd677c7b0cecfd','01M6NCECDB188CX4PJFSWX224X',_binary '¨ˇ',_binary '¨ˇ',_binary '¨ˇ',NULL,'TRUSTED_PROXY','UNKNOWN','curl/8.7.1','SUCCESS',NULL,'LOW','INTERNAL','POST /api/v1/subsystem-onboarding completed with HTTP Accepted','{\"path\": \"/api/v1/subsystem-onboarding\", \"method\": \"POST\", \"status_code\": 202}','[]',_binary '9ì\Ëä\Íit\”^\·‘î:ø\ÍEAû¶\ƒ\Z\\4nçH\ÎŸ∏‰∞¨','SHA-256',_binary '\ÓYpÉ0\»aJ≤?°\“àrõ\‘8©)J\–\0xY=ä¶!z',_binary 'âb8cafuBNâ¡\’{f˘g\Òõ\Ÿ3˘á\‹ä[≥g\ﬁ^',6),(7,202611,'01M6NCRKPGX5K0CPPQCZYSAA3M','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000002',NULL,'SECURITY','auth.login.concurrent_denied','2026-11-05 08:21:18.672','2026-11-05 08:21:18.672','USER','01M6NCCF26PJBZBZW1T4V0XAFQ','Êú¨Âú∞ÁÆ°ÁêÜÂëò',NULL,NULL,'auth.login.concurrent_denied','auth_account','01M6NCCF2679YEYAY2XJYE1CCK','admin',NULL,'01M6NCRKJ0TMQYYMW3EPTW41R7','805ff16d5296b4714a4e4bb86209c312','01M6NCRKJ0TMQYYMW3EPTW41R7',_binary '¨ˇ',NULL,NULL,NULL,'UNKNOWN','UNKNOWN','Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36','FAILURE',NULL,'MEDIUM','INTERNAL','Ë¥¶Âè∑Â∑≤ÊúâÊúâÊïà‰ºöËØùÔºåÊãíÁªùÂÖ∂‰ªñÁªàÁ´ØÂπ∂ÂèëÁôªÂΩï','{\"path\": \"/api/v1/auth/login\", \"method\": \"POST\"}','[]',_binary 'N<pQVéa\Ï§\”r˘ çú<å{\ËªK+U_\⁄}˚J≠\\','SHA-256',_binary 'âb8cafuBNâ¡\’{f˘g\Òõ\Ÿ3˘á\‹ä[≥g\ﬁ^',_binary '$üêL∞§©û∑\‘Bª\\0±\Ÿ˘î9Ω\◊Zí˚<\»G\˜bW',7),(8,202611,'01M6NCRMP6G884435P0XNK4JMR','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000002',NULL,'SECURITY','auth.login.session_replaced','2026-11-05 08:21:19.686','2026-11-05 08:21:19.686','USER','01M6NCCF26PJBZBZW1T4V0XAFQ','Êú¨Âú∞ÁÆ°ÁêÜÂëò','01M6NCRM0RG8XM5W05VVJ7MGXN',NULL,'auth.login.session_replaced','auth_session','01M6NCRM0RG8XM5W05VVJ7MGXN','admin',NULL,'01M6NCRMK89BDBQ0QX03W9XHWV','c4741b3e52337b4ee7cd11a0f1e90c1a','01M6NCRMK89BDBQ0QX03W9XHWV',_binary '¨ˇ',NULL,NULL,NULL,'UNKNOWN','UNKNOWN','Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36','SUCCESS',NULL,'MEDIUM','INTERNAL','Áî®Êà∑ÈáçÊñ∞È™åËØÅÂè£‰ª§Âπ∂ÈÄÄÂá∫Âéü‰ºöËØùÂêéÁôªÂΩï','{\"path\": \"/api/v1/auth/login\", \"method\": \"POST\"}','[]',_binary ',ç /Z°¢#∑\»s¶\Ùõâ\⁄\ﬂ=EñL<,)\—˛\‰,','SHA-256',_binary '$üêL∞§©û∑\‘Bª\\0±\Ÿ˘î9Ω\◊Zí˚<\»G\˜bW',_binary '/¯\Ã˚Ç™zNΩê¡\‡Ø\◊G”Å	´\….pæ£Ñvﬂé2',8),(9,202611,'01M6NCRX3R5AMRTP93ZXADB2GS','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000002',NULL,'SECURITY','auth.logout','2026-11-05 08:21:28.312','2026-11-05 08:21:28.312','USER','01M6NCCF26PJBZBZW1T4V0XAFQ','Êú¨Âú∞ÁÆ°ÁêÜÂëò','01M6NCRM0RG8XM5W05VVJ7MGXN',NULL,'auth.logout','auth_session','01M6NCRM0RG8XM5W05VVJ7MGXN','admin',NULL,'01M6NCRWZ8TFVFKRYM5ZEBYTFS','dab02003f885fac2b8dd70f2737a33b8','01M6NCRWZ8TFVFKRYM5ZEBYTFS',_binary '¨ˇ',NULL,NULL,NULL,'UNKNOWN','UNKNOWN','Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36','SUCCESS',NULL,'LOW','INTERNAL','Â∑≤ÈÄÄÂá∫ÊâÄÊúâÂ∫îÁî®Á≥ªÁªü','{\"path\": \"/api/v1/auth/logout\", \"method\": \"POST\"}','[]',_binary 'πâ]å¿\\n\œï´\◊6Öã#>Wøï\≈S^åcoP3nõî','SHA-256',_binary '/¯\Ã˚Ç™zNΩê¡\‡Ø\◊G”Å	´\….pæ£Ñvﬂé2',_binary 'D+\Î,\Ó\»4◊Ç\n–±üú∞«±1\◊BÌÜÅV\È&\'\Ÿ3',9);
/*!40000 ALTER TABLE `audit_event` ENABLE KEYS */;
UNLOCK TABLES;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`basic_platform`@`%`*/ /*!50003 TRIGGER `audit_event_no_update` BEFORE UPDATE ON `audit_event` FOR EACH ROW SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'audit_event is append-only: UPDATE rejected' */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;
/*!50003 SET @saved_cs_client      = @@character_set_client */ ;
/*!50003 SET @saved_cs_results     = @@character_set_results */ ;
/*!50003 SET @saved_col_connection = @@collation_connection */ ;
/*!50003 SET character_set_client  = utf8mb4 */ ;
/*!50003 SET character_set_results = utf8mb4 */ ;
/*!50003 SET collation_connection  = utf8mb4_0900_ai_ci */ ;
/*!50003 SET @saved_sql_mode       = @@sql_mode */ ;
/*!50003 SET sql_mode              = 'ONLY_FULL_GROUP_BY,STRICT_TRANS_TABLES,NO_ZERO_IN_DATE,NO_ZERO_DATE,ERROR_FOR_DIVISION_BY_ZERO,NO_ENGINE_SUBSTITUTION' */ ;
DELIMITER ;;
/*!50003 CREATE*/ /*!50017 DEFINER=`basic_platform`@`%`*/ /*!50003 TRIGGER `audit_event_purge_guard` BEFORE DELETE ON `audit_event` FOR EACH ROW SET @audit_retention_guard = IF(
    EXISTS (
      SELECT 1 FROM audit_archive_item item
       WHERE item.audit_row_id = OLD.id
         AND item.occurred_month = OLD.occurred_month
         AND item.purged_at IS NOT NULL
    ),
    0,
    (SELECT guard.reason
       FROM (SELECT 'audit_event DELETE requires a verified retention archive purge mark' AS reason) AS guard
       JOIN (SELECT 1 AS one UNION ALL SELECT 2) AS duplicate)
  ) */;;
DELIMITER ;
/*!50003 SET sql_mode              = @saved_sql_mode */ ;
/*!50003 SET character_set_client  = @saved_cs_client */ ;
/*!50003 SET character_set_results = @saved_cs_results */ ;
/*!50003 SET collation_connection  = @saved_col_connection */ ;

--
-- Table structure for table `audit_event_chain`
--

DROP TABLE IF EXISTS `audit_event_chain`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `audit_event_chain` (
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `environment_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `last_event_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `last_chain_hash` binary(32) NOT NULL,
  `last_sequence` bigint unsigned NOT NULL,
  `updated_at` datetime(3) NOT NULL,
  PRIMARY KEY (`tenant_id`,`application_id`,`environment_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `audit_event_chain`
--

LOCK TABLES `audit_event_chain` WRITE;
/*!40000 ALTER TABLE `audit_event_chain` DISABLE KEYS */;
INSERT INTO `audit_event_chain` VALUES ('01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000002','01M6NCRX3R5AMRTP93ZXADB2GS',_binary 'D+\Î,\Ó\»4◊Ç\n–±üú∞«±1\◊BÌÜÅV\È&\'\Ÿ3',9,'2026-11-05 08:21:28.312');
/*!40000 ALTER TABLE `audit_event_chain` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `audit_event_dedup`
--

DROP TABLE IF EXISTS `audit_event_dedup`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `audit_event_dedup` (
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `environment_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT '',
  `event_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `audit_row_id` bigint unsigned DEFAULT NULL,
  `occurred_month` int unsigned NOT NULL,
  `received_at` datetime(3) NOT NULL,
  PRIMARY KEY (`application_id`,`environment_id`,`event_id`),
  KEY `idx_audit_dedup_row` (`audit_row_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `audit_event_dedup`
--

LOCK TABLES `audit_event_dedup` WRITE;
/*!40000 ALTER TABLE `audit_event_dedup` DISABLE KEYS */;
INSERT INTO `audit_event_dedup` VALUES ('01J00000000000000000000001','01J00000000000000000000002','01M6NCDETG58W46V3NPYT1ZBE5',1,202611,'2026-11-05 08:15:13.241'),('01J00000000000000000000001','01J00000000000000000000002','01M6NCDZ1W3BEPE25CFKQ9HYH7',2,202611,'2026-11-05 08:15:29.853'),('01J00000000000000000000001','01J00000000000000000000002','01M6NCE85G10D46YHGVW36RGKG',3,202611,'2026-11-05 08:15:39.185'),('01J00000000000000000000001','01J00000000000000000000002','01M6NCEC9P2JJPBXQZZ163BDZ5',4,202611,'2026-11-05 08:15:43.415'),('01J00000000000000000000001','01J00000000000000000000002','01M6NCECZ2M2MXQM9500CBQ646',5,202611,'2026-11-05 08:15:44.098'),('01J00000000000000000000001','01J00000000000000000000002','01M6NCRKPGX5K0CPPQCZYSAA3M',7,202611,'2026-11-05 08:21:18.672'),('01J00000000000000000000001','01J00000000000000000000002','01M6NCRMP6G884435P0XNK4JMR',8,202611,'2026-11-05 08:21:19.686'),('01J00000000000000000000001','01J00000000000000000000002','01M6NCRX3R5AMRTP93ZXADB2GS',9,202611,'2026-11-05 08:21:28.312'),('01J00000000000000000000001','01J00000000000000000000002','platform-2400f984c0856da53215598b422bdd44',6,202611,'2026-11-05 08:15:44.469');
/*!40000 ALTER TABLE `audit_event_dedup` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `audit_ingestion_receipt`
--

DROP TABLE IF EXISTS `audit_ingestion_receipt`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `audit_ingestion_receipt` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `environment_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `client_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `request_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `trace_id` char(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `correlation_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `event_count` smallint unsigned NOT NULL,
  `accepted_count` smallint unsigned NOT NULL DEFAULT '0',
  `duplicate_count` smallint unsigned NOT NULL DEFAULT '0',
  `status` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `source_ip` varbinary(16) DEFAULT NULL,
  `user_agent` varchar(1000) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `received_at` datetime(3) NOT NULL,
  `created_at` datetime(3) NOT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_audit_ingestion_receipt_tenant_received` (`tenant_id`,`received_at`),
  KEY `idx_audit_ingestion_receipt_delivery` (`application_id`,`request_id`,`received_at`),
  KEY `idx_audit_ingestion_receipt_correlation` (`correlation_id`,`received_at`),
  KEY `fk_audit_ingestion_receipt_environment` (`environment_id`),
  CONSTRAINT `fk_audit_ingestion_receipt_application` FOREIGN KEY (`application_id`) REFERENCES `platform_application` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_audit_ingestion_receipt_environment` FOREIGN KEY (`environment_id`) REFERENCES `platform_application_environment` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_audit_ingestion_receipt_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `audit_ingestion_receipt`
--

LOCK TABLES `audit_ingestion_receipt` WRITE;
/*!40000 ALTER TABLE `audit_ingestion_receipt` DISABLE KEYS */;
/*!40000 ALTER TABLE `audit_ingestion_receipt` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `audit_retention_task`
--

DROP TABLE IF EXISTS `audit_retention_task`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `audit_retention_task` (
  `task_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `requested_by` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `mode` varchar(16) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `status` varchar(16) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `archive_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `worker_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `cutoff_at` datetime(3) NOT NULL,
  `candidate_count` bigint unsigned NOT NULL DEFAULT '0',
  `processed_count` bigint unsigned NOT NULL DEFAULT '0',
  `failure_code` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `failure_message` varchar(1000) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` datetime(3) NOT NULL,
  `started_at` datetime(3) DEFAULT NULL,
  `completed_at` datetime(3) DEFAULT NULL,
  PRIMARY KEY (`task_id`),
  KEY `idx_audit_retention_task_tenant_status_created` (`tenant_id`,`status`,`created_at`),
  KEY `idx_audit_retention_task_claim` (`status`,`started_at`,`created_at`),
  KEY `idx_audit_retention_task_application_cutoff` (`application_id`,`cutoff_at`),
  KEY `fk_audit_retention_task_requested_by` (`requested_by`),
  CONSTRAINT `fk_audit_retention_task_application` FOREIGN KEY (`application_id`) REFERENCES `platform_application` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_audit_retention_task_requested_by` FOREIGN KEY (`requested_by`) REFERENCES `iam_user` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_audit_retention_task_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `audit_retention_task`
--

LOCK TABLES `audit_retention_task` WRITE;
/*!40000 ALTER TABLE `audit_retention_task` DISABLE KEYS */;
/*!40000 ALTER TABLE `audit_retention_task` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `authz_application_authorization_policy`
--

DROP TABLE IF EXISTS `authz_application_authorization_policy`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `authz_application_authorization_policy` (
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `max_effective_roles` smallint unsigned NOT NULL DEFAULT '0',
  `source_type` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `source_identifier` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `catalog_version` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `catalog_hash` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `last_synced_at` datetime(3) DEFAULT NULL,
  `last_synced_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`tenant_id`,`application_id`),
  KEY `idx_authz_application_policy_limit` (`tenant_id`,`max_effective_roles`),
  KEY `fk_authz_application_policy_application` (`application_id`),
  CONSTRAINT `fk_authz_application_policy_application` FOREIGN KEY (`application_id`) REFERENCES `platform_application` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_authz_application_policy_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Application-owned authorization catalog policy constraints; zero max_effective_roles means unlimited.';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `authz_application_authorization_policy`
--

LOCK TABLES `authz_application_authorization_policy` WRITE;
/*!40000 ALTER TABLE `authz_application_authorization_policy` DISABLE KEYS */;
/*!40000 ALTER TABLE `authz_application_authorization_policy` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `authz_authorization_catalog`
--

DROP TABLE IF EXISTS `authz_authorization_catalog`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `authz_authorization_catalog` (
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `catalog_version` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `catalog_hash` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `claims_role_config_hash` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT '',
  `previous_catalog_version` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT '',
  `previous_catalog_hash` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT '',
  `previous_claims_role_config_hash` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT '',
  `source_type` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `source_identifier` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `sync_status` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `last_synced_at` datetime(3) DEFAULT NULL,
  `last_synced_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `error_message` varchar(2000) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`tenant_id`,`application_id`),
  KEY `idx_authz_catalog_sync_status` (`tenant_id`,`sync_status`),
  KEY `idx_authz_catalog_version` (`application_id`,`catalog_version`),
  CONSTRAINT `fk_authz_catalog_application` FOREIGN KEY (`application_id`) REFERENCES `platform_application` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_authz_catalog_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Latest platform-side authorization catalog synchronization state; subsystem remains the catalog owner.';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `authz_authorization_catalog`
--

LOCK TABLES `authz_authorization_catalog` WRITE;
/*!40000 ALTER TABLE `authz_authorization_catalog` DISABLE KEYS */;
INSERT INTO `authz_authorization_catalog` VALUES ('01J00000000000000000000000','01J00000000000000000000001','v1-platform-builtin','sha256:707946e6805d775c83d6858b588145f1300b012707ed23484727a65ff0ee7e6d','','','','','BUILTIN','platform:bootstrap','SYNCED','2026-11-05 08:15:13.233','01M6NCCF26PJBZBZW1T4V0XAFQ',NULL,'2026-11-05 08:15:13.233','01M6NCCF26PJBZBZW1T4V0XAFQ','2026-11-05 08:15:13.233','01M6NCCF26PJBZBZW1T4V0XAFQ');
/*!40000 ALTER TABLE `authz_authorization_catalog` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `authz_permission`
--

DROP TABLE IF EXISTS `authz_permission`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `authz_permission` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `resource_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `code` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `action` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `name` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL,
  `description` varchar(1000) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `risk_level` varchar(16) COLLATE utf8mb4_unicode_ci NOT NULL,
  `grant_policy` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'DEFAULT',
  `status` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_permission_code` (`application_id`,`code`),
  UNIQUE KEY `uk_resource_action` (`resource_id`,`action`),
  KEY `idx_permission_tenant` (`tenant_id`,`application_id`,`status`),
  CONSTRAINT `fk_authz_permission_application` FOREIGN KEY (`application_id`) REFERENCES `platform_application` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_authz_permission_resource` FOREIGN KEY (`resource_id`) REFERENCES `authz_resource` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_authz_permission_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `authz_permission`
--

LOCK TABLES `authz_permission` WRITE;
/*!40000 ALTER TABLE `authz_permission` DISABLE KEYS */;
INSERT INTO `authz_permission` VALUES ('01J00000000000000000000050','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000010','platform:user:read','read','Êü•ÁúãÁî®Êà∑',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000051','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000010','platform:user:create','create','ÂàõÂª∫Áî®Êà∑',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000052','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000011','platform:account:read','read','Êü•ÁúãË¥¶Âè∑',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000053','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000011','platform:account:update','update','Êõ¥Êñ∞Ë¥¶Âè∑',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000054','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000012','platform:organization:read','read','Êü•ÁúãÁªÑÁªá',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000055','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000012','platform:organization:create','create','ÂàõÂª∫ÁªÑÁªá',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000056','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000013','platform:position:read','read','Êü•ÁúãÂ≤ó‰Ωç',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000057','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000013','platform:position:create','create','ÂàõÂª∫Â≤ó‰Ωç',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000058','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000014','platform:membership:read','read','Êü•Áúã‰ªªËÅå',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000059','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000014','platform:membership:create','create','ÂàõÂª∫‰ªªËÅå',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000060','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000014','platform:membership:update','update','Êõ¥Êñ∞‰ªªËÅå',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000061','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000015','platform:resource:read','read','Êü•ÁúãËµÑÊ∫êÂÆö‰πâ',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000062','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000015','platform:resource:create','create','ÂàõÂª∫ËµÑÊ∫êÂÆö‰πâ',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000063','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000016','platform:permission:read','read','Êü•ÁúãÊùÉÈôêÁÇπ',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000064','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000016','platform:permission:create','create','ÂàõÂª∫ÊùÉÈôêÁÇπ',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000065','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000017','platform:role:read','read','Êü•ÁúãËßíËâ≤',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000066','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000017','platform:role:create','create','ÂàõÂª∫ËßíËâ≤',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000067','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000017','platform:role:update','update','Êõ¥Êñ∞ËßíËâ≤',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000068','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000018','platform:role-binding:read','read','Êü•ÁúãËßíËâ≤ÁªëÂÆö',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000069','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000018','platform:role-binding:create','create','ÂàõÂª∫ËßíËâ≤ÁªëÂÆö',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000070','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000018','platform:role-binding:update','update','Êõ¥Êñ∞ËßíËâ≤ÁªëÂÆö',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000071','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000019','platform:authorization:check','check','ÊâßË°åÊéàÊùÉÂà§ÂÆö',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000072','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000020','platform:audit:view','view','Êü•ÁúãÂÆ°ËÆ°Êó•Âøó',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000073','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000020','platform:audit:ingest','ingest','Êé•Êî∂ÂÆ°ËÆ°‰∫ã‰ª∂',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000074','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000020','platform:audit:export','export','ÂØºÂá∫ÂÆ°ËÆ°Êó•Âøó',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000075','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000021','platform:config-namespace:read','read','Êü•ÁúãÈÖçÁΩÆÂëΩÂêçÁ©∫Èó¥',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000076','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000021','platform:config-namespace:create','create','ÂàõÂª∫ÈÖçÁΩÆÂëΩÂêçÁ©∫Èó¥',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000077','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000022','platform:config-item:read','read','Êü•ÁúãÈÖçÁΩÆÈ°π',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000078','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000022','platform:config-item:create','create','ÂàõÂª∫ÈÖçÁΩÆÈ°π',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000079','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000022','platform:config-item:update','update','Êõ¥Êñ∞ÈÖçÁΩÆÈ°π',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000080','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000023','platform:config-release:publish','publish','ÂèëÂ∏ÉÈÖçÁΩÆ',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000081','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000023','platform:config-release:read','read','Êü•ÁúãÈÖçÁΩÆÂèëÂ∏ÉËÆ∞ÂΩï',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000082','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000024','platform:config:read','read','ËØªÂèñÂ∑≤ÂèëÂ∏ÉÈÖçÁΩÆ',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000083','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000010','platform:user:update','update','Êõ¥Êñ∞Áî®Êà∑',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:06.101',NULL,'2026-11-05 08:14:06.101',NULL),('01J00000000000000000000110','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000100','platform:security-policy:read','read','Êü•ÁúãÁôªÂΩïÂÆâÂÖ®Á≠ñÁï•',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.159',NULL,'2026-11-05 08:14:07.159',NULL),('01J00000000000000000000111','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000100','platform:security-policy:update','update','Êõ¥Êñ∞ÁôªÂΩïÂÆâÂÖ®Á≠ñÁï•',NULL,'HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.159',NULL,'2026-11-05 08:14:07.159',NULL),('01J00000000000000000000112','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000101','platform:locked-account:read','read','Êü•ÁúãÈîÅÂÆöË¥¶Âè∑',NULL,'MEDIUM','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.159',NULL,'2026-11-05 08:14:07.159',NULL),('01J00000000000000000000113','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000101','platform:locked-account:unlock','unlock','Ëß£Èô§Ë¥¶Âè∑ÈîÅÂÆö',NULL,'HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.159',NULL,'2026-11-05 08:14:07.159',NULL),('01J00000000000000000000130','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000120','platform:settings:read','read','Êü•ÁúãÂπ≥Âè∞Âü∫Á°ÄËÆæÁΩÆ',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.596',NULL,'2026-11-05 08:14:07.596',NULL),('01J00000000000000000000131','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000120','platform:settings:update','update','Êõ¥Êñ∞Âπ≥Âè∞Âü∫Á°ÄËÆæÁΩÆ',NULL,'HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.596',NULL,'2026-11-05 08:14:07.596',NULL),('01J00000000000000000000132','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000121','platform:notification-setting:read','read','Êü•ÁúãÈÄöÁü•ËÆæÁΩÆ',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.596',NULL,'2026-11-05 08:14:07.596',NULL),('01J00000000000000000000133','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000121','platform:notification-setting:update','update','Êõ¥Êñ∞ÈÄöÁü•ËÆæÁΩÆ',NULL,'MEDIUM','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.596',NULL,'2026-11-05 08:14:07.596',NULL),('01J00000000000000000000134','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000122','platform:dictionary:read','read','Êü•Áúã‰∏öÂä°Â≠óÂÖ∏',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.596',NULL,'2026-11-05 08:14:07.596',NULL),('01J00000000000000000000135','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000122','platform:dictionary:create','create','ÂàõÂª∫‰∏öÂä°Â≠óÂÖ∏',NULL,'MEDIUM','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.596',NULL,'2026-11-05 08:14:07.596',NULL),('01J00000000000000000000136','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000122','platform:dictionary:update','update','Êõ¥Êñ∞‰∏öÂä°Â≠óÂÖ∏',NULL,'MEDIUM','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.596',NULL,'2026-11-05 08:14:07.596',NULL),('01J00000000000000000000137','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000123','platform:dictionary-item:read','read','Êü•Áúã‰∏öÂä°Â≠óÂÖ∏È°π',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.596',NULL,'2026-11-05 08:14:07.596',NULL),('01J00000000000000000000138','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000123','platform:dictionary-item:create','create','ÂàõÂª∫‰∏öÂä°Â≠óÂÖ∏È°π',NULL,'MEDIUM','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.596',NULL,'2026-11-05 08:14:07.596',NULL),('01J00000000000000000000139','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000123','platform:dictionary-item:update','update','Êõ¥Êñ∞‰∏öÂä°Â≠óÂÖ∏È°π',NULL,'MEDIUM','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.596',NULL,'2026-11-05 08:14:07.596',NULL),('01J00000000000000000000140','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000011','platform:account:create','create','ÂàõÂª∫Êú¨Âú∞Ë¥¶Âè∑','‰∏∫Â∑≤ÊúâÁî®Êà∑ÂàõÂª∫ HUMAN/LOCAL Ë¥¶Âè∑ÂèäÂàùÂßãÂØÜÁ†ÅÂá≠ÊçÆ„ÄÇ','HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.761',NULL,'2026-11-05 08:14:07.761',NULL),('01J00000000000000000000141','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000011','platform:account:password-initialize','password-initialize','ÂàùÂßãÂåñË¥¶Âè∑ÂØÜÁ†Å','‰ªÖ‰∏∫Â∞öÊú™Êã•ÊúâÊú¨Âú∞ÂØÜÁ†ÅÂá≠ÊçÆÁöÑ HUMAN/LOCAL Ë¥¶Âè∑ÂàùÂßãÂåñÂØÜÁ†Å„ÄÇ','HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.761',NULL,'2026-11-05 08:14:07.761',NULL),('01J00000000000000000000142','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000011','platform:account:password-reset','password-reset','ÁÆ°ÁêÜÂëòÈáçÁΩÆË¥¶Âè∑ÂØÜÁ†Å','ÁîüÊàêÂº∫ÂØÜÁ†ÅÂπ∂‰ªÖÂú®ÂΩìÂâçÂìçÂ∫î‰∏≠ËøîÂõûÔºå‰æõÁÆ°ÁêÜÂëòÁ∫ø‰∏ã‰∫§‰ªò„ÄÇ','HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.761',NULL,'2026-11-05 08:14:07.761',NULL),('01J00000000000000000000160','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000150','platform:application:read','read','Êü•ÁúãÊé•ÂÖ•Â∫îÁî®','Êü•ËØ¢Êé•ÂÖ•Â∫îÁî®ÂèäÂÖ∂Âü∫Êú¨Ê≥®ÂÜå‰ø°ÊÅØ„ÄÇ','LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.955',NULL,'2026-11-05 08:14:07.955',NULL),('01J00000000000000000000161','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000150','platform:application:create','create','ÂàõÂª∫Êé•ÂÖ•Â∫îÁî®','Ê≥®ÂÜåÊñ∞ÁöÑÊé•ÂÖ•Â∫îÁî®„ÄÇ','MEDIUM','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.955',NULL,'2026-11-05 08:14:07.955',NULL),('01J00000000000000000000162','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000150','platform:application:update','update','Êõ¥Êñ∞Êé•ÂÖ•Â∫îÁî®','Êõ¥Êñ∞Êé•ÂÖ•Â∫îÁî®ËµÑÊñôÊàñÂÖ∂ÁîüÂëΩÂë®ÊúüÁä∂ÊÄÅ„ÄÇ','MEDIUM','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.955',NULL,'2026-11-05 08:14:07.955',NULL),('01J00000000000000000000163','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000151','platform:application-environment:read','read','Êü•ÁúãÂ∫îÁî®ÁéØÂ¢É','Êü•ËØ¢Êé•ÂÖ•Â∫îÁî®ÁöÑÁéØÂ¢ÉÈÖçÁΩÆ„ÄÇ','LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.955',NULL,'2026-11-05 08:14:07.955',NULL),('01J00000000000000000000164','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000151','platform:application-environment:create','create','ÂàõÂª∫Â∫îÁî®ÁéØÂ¢É','‰∏∫Êé•ÂÖ•Â∫îÁî®ÂàõÂª∫ÁéØÂ¢ÉËæπÁïå„ÄÇ','MEDIUM','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.955',NULL,'2026-11-05 08:14:07.955',NULL),('01J00000000000000000000165','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000151','platform:application-environment:update','update','Êõ¥Êñ∞Â∫îÁî®ÁéØÂ¢É','Êõ¥Êñ∞Â∫îÁî®ÁéØÂ¢ÉËµÑÊñôÊàñÂÖ∂ÂêØÁî®Áä∂ÊÄÅ„ÄÇ','MEDIUM','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.955',NULL,'2026-11-05 08:14:07.955',NULL),('01J00000000000000000000166','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000152','platform:oauth-client:read','read','Êü•Áúã OAuth ÂÆ¢Êà∑Á´Ø','Êü•ËØ¢ OAuth ÂÆ¢Êà∑Á´Ø„ÄÅÊéàÊùÉËåÉÂõ¥ÂíåÂõûË∞ÉÂú∞ÂùÄÁöÑÈùûÊïèÊÑü‰ø°ÊÅØ„ÄÇ','LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.955',NULL,'2026-11-05 08:14:07.955',NULL),('01J00000000000000000000167','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000152','platform:oauth-client:create','create','ÂàõÂª∫ OAuth ÂÆ¢Êà∑Á´Ø','ÂàõÂª∫ OAuth ÂÆ¢Êà∑Á´ØÂèäÂÖ∂ÂàùÂßãÂèóÊéßÈÖçÁΩÆ„ÄÇ','HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.955',NULL,'2026-11-05 08:14:07.955',NULL),('01J00000000000000000000168','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000152','platform:oauth-client:scope-update','scope-update','Êõ¥Êñ∞ OAuth ÂÆ¢Êà∑Á´ØËåÉÂõ¥','ÊõøÊç¢ OAuth ÂÆ¢Êà∑Á´ØÂÖÅËÆ∏Áî≥ËØ∑ÁöÑ scope ÈõÜÂêà„ÄÇ','HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.955',NULL,'2026-11-05 08:14:07.955',NULL),('01J00000000000000000000169','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000152','platform:oauth-client:redirect-uri-update','redirect-uri-update','Êõ¥Êñ∞ OAuth ÂõûË∞ÉÂú∞ÂùÄ','ÊõøÊç¢ OAuth ÂÆ¢Êà∑Á´ØÂÖÅËÆ∏‰ΩøÁî®ÁöÑÂõûË∞ÉÂú∞ÂùÄ„ÄÇ','HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.955',NULL,'2026-11-05 08:14:07.955',NULL),('01J00000000000000000000170','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000152','platform:oauth-client:disable','disable','Á¶ÅÁî® OAuth ÂÆ¢Êà∑Á´Ø','Á¶ÅÁî® OAuth ÂÆ¢Êà∑Á´ØÂπ∂Êí§ÈîÄÂÖ∂‰ªçÊúâÊïàÁöÑÂØÜÈí•„ÄÇ','HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.955',NULL,'2026-11-05 08:14:07.955',NULL),('01J00000000000000000000171','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000153','platform:oauth-client-credential:create','create','ÂàõÂª∫ OAuth ÂÆ¢Êà∑Á´ØÂØÜÈí•','ÂàõÂª∫È¢ùÂ§ñÂÆ¢Êà∑Á´ØÂØÜÈí•ÔºåÊòéÊñá‰ªÖÂú®ÂΩìÂâçÂìçÂ∫î‰∏≠ËøîÂõû„ÄÇ','HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.955',NULL,'2026-11-05 08:14:07.955',NULL),('01J00000000000000000000172','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000153','platform:oauth-client-credential:rotate','rotate','ËΩÆÊç¢ OAuth ÂÆ¢Êà∑Á´ØÂØÜÈí•','ÁîüÊàêÊñ∞ÂØÜÈí•ÔºåÂπ∂Âú®ÂèóÈôêÈáçÂè†ÊúüÂêéÊí§ÈîÄÊóßÂØÜÈí•„ÄÇ','HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.955',NULL,'2026-11-05 08:14:07.955',NULL),('01J00000000000000000000173','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000153','platform:oauth-client-credential:disable','disable','Á¶ÅÁî® OAuth ÂÆ¢Êà∑Á´ØÂØÜÈí•','Êí§ÈîÄÊåáÂÆöÂÆ¢Êà∑Á´ØÂØÜÈí•Ôºå‰∏çÊö¥Èú≤ÂØÜÈí•ÊëòË¶ÅÊàñÊòéÊñá„ÄÇ','HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:07.955',NULL,'2026-11-05 08:14:07.955',NULL),('01J00000000000000000000174','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000151','platform:application-environment:delete','delete','Âà†Èô§Â∫îÁî®ÁéØÂ¢É','Êí§ÈîÄÈùûÂºÄÂèëÁéØÂ¢ÉÊé•ÂÖ•ÔºåÂπ∂Ê∏ÖÁêÜËØ•ÁéØÂ¢ÉÊ¥æÁîüÁöÑÁôªÂΩïÁõÆÊ†áÂíå OAuth ÂÆ¢Êà∑Á´ØÈÖçÁΩÆ„ÄÇ','HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:13.356',NULL,'2026-11-05 08:14:13.356',NULL),('01J00000000000000000000175','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000012','platform:organization:update','update','ÁºñËæëÁªÑÁªá','ÁºñËæëÁªÑÁªáÂêçÁß∞„ÄÅ‰∏äÁ∫ßÁªÑÁªáÂíåÊéíÂ∫èÔºõÂêéÁ´Ø‰ºöÊ†°È™åÂ±ÇÁ∫ßÂπ∂ÂéüÂ≠êÊõ¥Êñ∞Â≠êÊ†ëË∑ØÂæÑ„ÄÇ','MEDIUM','DEFAULT','ACTIVE',1,'2026-11-05 08:14:14.453',NULL,'2026-11-05 08:14:14.453',NULL),('01J00000000000000000000176','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000012','platform:organization:delete','delete','Âà†Èô§ÁªÑÁªá','ÈÄªËæëÂà†Èô§ÁªÑÁªáÂ≠êÊ†ëÔºåÂπ∂ÂêåÊ≠•ÂÅúÁî®ÂÖ≥ËÅîÂ≤ó‰ΩçÂíå‰ªªËÅåÂÖ≥Á≥ª„ÄÇ','HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:14.453',NULL,'2026-11-05 08:14:14.453',NULL),('01J00000000000000000000177','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000013','platform:position:delete','delete','Âà†Èô§Â≤ó‰Ωç','ÈÄªËæëÂà†Èô§Â≤ó‰ΩçÔºåÂêåÊ≠•ÂÅúÁî®ÂÖ≥ËÅî‰ªªËÅåÂÖ≥Á≥ªÔºåÂπ∂‰ΩøÂ≤ó‰ΩçÁªßÊâøÊéàÊùÉÂ§±Êïà„ÄÇ','HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:14.771',NULL,'2026-11-05 08:14:14.771',NULL),('01J00000000000000000000184','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000180','platform:identity-provider:read','read','Êü•ÁúãÂ§ñÈÉ®Ë∫´‰ªΩÊèê‰æõÂïÜ','Êü•ËØ¢ÂèóÊéßÂ§ñÈÉ®Ë∫´‰ªΩÊèê‰æõÂïÜÈÖçÁΩÆÁöÑÈùûÊïèÊÑüÂÖÉÊï∞ÊçÆ„ÄÇ','LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:09.349',NULL,'2026-11-05 08:14:09.349',NULL),('01J00000000000000000000185','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000180','platform:identity-provider:create','create','ÂàõÂª∫Â§ñÈÉ®Ë∫´‰ªΩÊèê‰æõÂïÜ','Ê≥®ÂÜåÂ§ñÈÉ®Ë∫´‰ªΩÊèê‰æõÂïÜÁöÑÊú¨Âú∞ÂèóÊéßÈÖçÁΩÆ„ÄÇ','HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:09.349',NULL,'2026-11-05 08:14:09.349',NULL),('01J00000000000000000000186','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000180','platform:identity-provider:update','update','Êõ¥Êñ∞Â§ñÈÉ®Ë∫´‰ªΩÊèê‰æõÂïÜ','Êõ¥Êñ∞Â§ñÈÉ®Ë∫´‰ªΩÊèê‰æõÂïÜÊòæÁ§∫‰ø°ÊÅØÊàñÂêØÂÅúÁä∂ÊÄÅ„ÄÇ','HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:09.349',NULL,'2026-11-05 08:14:09.349',NULL),('01J00000000000000000000187','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000181','platform:identity-binding:read','read','Êü•ÁúãÂ§ñÈÉ®Ë∫´‰ªΩÁªëÂÆö','Êü•ËØ¢Áî®Êà∑‰∏éÂ§ñÈÉ®Ë∫´‰ªΩ‰∏ª‰ΩìÁöÑÁªëÂÆöÂÖÉÊï∞ÊçÆÔºå‰∏çËøîÂõûÂ§ñÈÉ®‰∏ª‰ΩìÊòéÊñá„ÄÇ','MEDIUM','DEFAULT','ACTIVE',1,'2026-11-05 08:14:09.349',NULL,'2026-11-05 08:14:09.349',NULL),('01J00000000000000000000188','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000181','platform:identity-binding:create','create','ÂàõÂª∫Â§ñÈÉ®Ë∫´‰ªΩÁªëÂÆö','Â∞ÜÂ∑≤Ê†°È™åÁöÑÂ§ñÈÉ®Ë∫´‰ªΩ‰∏ª‰ΩìÁªëÂÆöÂà∞Âπ≥Âè∞Áî®Êà∑„ÄÇ','HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:09.349',NULL,'2026-11-05 08:14:09.349',NULL),('01J00000000000000000000189','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000181','platform:identity-binding:delete','delete','Ëß£ÁªëÂ§ñÈÉ®Ë∫´‰ªΩ','Ëß£Èô§Áî®Êà∑‰∏éÂ§ñÈÉ®Ë∫´‰ªΩ‰∏ª‰Ωì‰πãÈó¥ÁöÑÁªëÂÆö„ÄÇ','HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:09.349',NULL,'2026-11-05 08:14:09.349',NULL),('01J00000000000000000000190','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000182','platform:oauth-client:post-logout-redirect-uri-update','post-logout-redirect-uri-update','Êõ¥Êñ∞ÁôªÂá∫ÂêéÂõûË∞ÉÂú∞ÂùÄ','ÊõøÊç¢ OAuth ÂÆ¢Êà∑Á´ØÁã¨Á´ãÁôªËÆ∞ÁöÑÁôªÂá∫ÂêéÂõûË∞ÉÂú∞ÂùÄÈõÜÂêà„ÄÇ','HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:09.349',NULL,'2026-11-05 08:14:09.349',NULL),('01J00000000000000000000191','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000183','platform:oauth-client:jwk-update','jwk-update','Êõ¥Êñ∞ OAuth ÂÆ¢Êà∑Á´ØÂÖ¨Èí•','ÊõøÊç¢ OAuth ÂÆ¢Êà∑Á´ØÁî®‰∫é private_key_jwt ‰∏é JAR ÁöÑÂÖ¨ÂºÄ JWK ÈõÜÂêà„ÄÇ','HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:09.349',NULL,'2026-11-05 08:14:09.349',NULL),('01J00000000000000000000192','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000192','platform:application-login-target:read','read','Êü•ÁúãÂ∫îÁî®ÁôªÂΩïÁõÆÊ†á',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:11.740',NULL,'2026-11-05 08:14:11.740',NULL),('01J00000000000000000000193','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000192','platform:application-login-target:create','create','ÂàõÂª∫Â∫îÁî®ÁôªÂΩïÁõÆÊ†á',NULL,'MEDIUM','DEFAULT','ACTIVE',1,'2026-11-05 08:14:11.740',NULL,'2026-11-05 08:14:11.740',NULL),('01J00000000000000000000194','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000192','platform:application-login-target:update','update','Êõ¥Êñ∞Â∫îÁî®ÁôªÂΩïÁõÆÊ†á',NULL,'MEDIUM','DEFAULT','ACTIVE',1,'2026-11-05 08:14:11.740',NULL,'2026-11-05 08:14:11.740',NULL),('01J00000000000000000000195','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000193','platform:notification:template:read','template-read','Êü•ÁúãÈÄöÁü•Ê®°Êùø',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:11.740',NULL,'2026-11-05 08:14:11.740',NULL),('01J00000000000000000000196','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000193','platform:notification:template:create','template-create','ÂàõÂª∫ÈÄöÁü•Ê®°Êùø',NULL,'MEDIUM','DEFAULT','ACTIVE',1,'2026-11-05 08:14:11.740',NULL,'2026-11-05 08:14:11.740',NULL),('01J00000000000000000000197','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000193','platform:notification:template:update','template-update','Êõ¥Êñ∞ÈÄöÁü•Ê®°Êùø',NULL,'MEDIUM','DEFAULT','ACTIVE',1,'2026-11-05 08:14:11.740',NULL,'2026-11-05 08:14:11.740',NULL),('01J00000000000000000000198','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000193','platform:notification:operate','operate','ÂàõÂª∫ÈÄöÁü•Âπ∂ÁÆ°ÁêÜÊäïÈÄí',NULL,'MEDIUM','DEFAULT','ACTIVE',1,'2026-11-05 08:14:11.740',NULL,'2026-11-05 08:14:11.740',NULL),('01J00000000000000000000208','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000196','platform:file:upload','file-upload','‰∏ä‰º†Êú¨Âú∞Êñá‰ª∂',NULL,'MEDIUM','DEFAULT','ACTIVE',1,'2026-11-05 08:14:11.740',NULL,'2026-11-05 08:14:11.740',NULL),('01J00000000000000000000209','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000196','platform:file:download','file-download','‰∏ãËΩΩÊéàÊùÉÊñá‰ª∂',NULL,'MEDIUM','DEFAULT','ACTIVE',1,'2026-11-05 08:14:11.740',NULL,'2026-11-05 08:14:11.740',NULL),('01J00000000000000000000210','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000196','platform:file:cleanup','file-cleanup','Ê∏ÖÁêÜËøáÊúüÊñá‰ª∂',NULL,'HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:11.740',NULL,'2026-11-05 08:14:11.740',NULL),('01J00000000000000000000211','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000196','platform:async-job:create','job-create','ÂàõÂª∫ÂºÇÊ≠•‰ªªÂä°',NULL,'MEDIUM','DEFAULT','ACTIVE',1,'2026-11-05 08:14:11.740',NULL,'2026-11-05 08:14:11.740',NULL),('01J00000000000000000000212','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000196','platform:async-job:read','job-read','Êü•ÁúãÂºÇÊ≠•‰ªªÂä°',NULL,'LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:11.740',NULL,'2026-11-05 08:14:11.740',NULL),('01J00000000000000000000213','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000196','platform:async-job:cancel','job-cancel','ÂèñÊ∂àÂºÇÊ≠•‰ªªÂä°',NULL,'HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:11.740',NULL,'2026-11-05 08:14:11.740',NULL),('01J00000000000000000000214','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000196','platform:async-job:retry','job-retry','ÈáçËØïÂºÇÊ≠•‰ªªÂä°',NULL,'HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:11.740',NULL,'2026-11-05 08:14:11.740',NULL),('01J00000000000000000000215','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000196','platform:async-job:rerun','job-rerun','ÈáçÊñ∞ÊâßË°åÂºÇÊ≠•‰ªªÂä°',NULL,'HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:11.740',NULL,'2026-11-05 08:14:11.740',NULL),('01J00000000000000000000217','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000216','platform:tenant:authorization-catalog-clone','authorization-catalog-clone','Ë∑®ÁßüÊà∑ÊéàÊùÉÁõÆÂΩïÂÖãÈöÜ','ÊääÂΩìÂâçÁßüÊà∑ÁöÑÈùôÊÄÅÊéàÊùÉÁõÆÂΩïÂÖãÈöÜÂà∞ÂÖ∂‰ªñÁßüÊà∑Ôºõ‰ªÖÊéà‰∫àÂπ≥Âè∞Á∫ßËøêÁª¥ËßíËâ≤ÔºåÊôÆÈÄöÁßüÊà∑ÁÆ°ÁêÜÂëò‰∏çÂæóÊåÅÊúâ„ÄÇ','HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:17.028',NULL,'2026-11-05 08:14:17.028',NULL),('01J00000000000000000000218','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000196','platform:file:bind','file-bind','Áª¥Êä§Êñá‰ª∂ËµÑÊ∫êÁªëÂÆö','Â∞ÜÊñá‰ª∂ÁªëÂÆöÊàñËß£ÁªëÂà∞‰∏öÂä°ËµÑÊ∫ê','HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:16.551',NULL,'2026-11-05 08:14:16.551',NULL),('01J00000000000000000000310','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000302','platform:contract:create','create','ÂàõÂª∫‰∏éÊèê‰∫§ÂêàÂêå','ÂàõÂª∫Êú¨‰∫∫ÂêàÂêåÂπ∂Êèê‰∫§ÂÆ°Êâπ„ÄÇ','MEDIUM','DEFAULT','ACTIVE',1,'2026-11-05 08:14:13.043',NULL,'2026-11-05 08:14:13.043',NULL),('01J00000000000000000000311','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000302','platform:contract:read','read','Êü•ÁúãÂêàÂêå','Êü•ÁúãÊú¨‰∫∫ÂêàÂêå„ÄÇ','LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:13.043',NULL,'2026-11-05 08:14:13.043',NULL),('01J00000000000000000000312','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000302','platform:contract:edit','edit','ÂèòÊõ¥ÂêàÂêåÁä∂ÊÄÅ','ÊâßË°åÂêàÂêåÁä∂ÊÄÅÂèòÊõ¥„ÄÇ','MEDIUM','DEFAULT','ACTIVE',1,'2026-11-05 08:14:13.043',NULL,'2026-11-05 08:14:13.043',NULL),('01J00000000000000000000313','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000302','platform:contract:manage','manage','ÁÆ°ÁêÜÂÖ®ÈÉ®ÂêàÂêå','Ë∑®Ë¥üË¥£‰∫∫ÁÆ°ÁêÜÂêàÂêå„ÄÇ','HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:13.043',NULL,'2026-11-05 08:14:13.043',NULL),('01J00000000000000000000314','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000303','platform:approval:process','process','Â§ÑÁêÜÂêàÂêåÂÆ°Êâπ','Â§ÑÁêÜÂàÜÈÖçÁªôÂΩìÂâçÁî®Êà∑ÁöÑÂêàÂêåÂÆ°Êâπ‰ªªÂä°„ÄÇ','MEDIUM','DEFAULT','ACTIVE',1,'2026-11-05 08:14:13.043',NULL,'2026-11-05 08:14:13.043',NULL),('01J00000000000000000000315','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000303','platform:approval:view','view','Êü•ÁúãÂêàÂêåÂÆ°Êâπ','Êü•ÁúãÊúâÊùÉËÆøÈóÆÁöÑÂêàÂêåÂÆ°Êâπ„ÄÇ','LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:13.043',NULL,'2026-11-05 08:14:13.043',NULL),('01J00000000000000000000316','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000303','platform:approval:manage','manage','ÁÆ°ÁêÜÂêàÂêåÂÆ°Êâπ','ÁÆ°ÁêÜÂíåÂÇ¨ÂäûÂÖ®ÈÉ®ÂêàÂêåÂÆ°Êâπ„ÄÇ','HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:13.043',NULL,'2026-11-05 08:14:13.043',NULL),('01J00000000000000000000317','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000304','platform:approval_rule:manage','manage','ÁÆ°ÁêÜÂêàÂêåÂÆ°ÊâπËßÑÂàô','ÂàõÂª∫„ÄÅ‰øÆÊîπÂíåÂà†Èô§ÂêàÂêåÂÆ°ÊâπËßÑÂàô„ÄÇ','HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:13.043',NULL,'2026-11-05 08:14:13.043',NULL),('01J00000000000000000000330','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000010','platform:user:delete','delete','Âà†Èô§Áî®Êà∑','ÈÄªËæëÂà†Èô§Áî®Êà∑ÔºåÂÅúÁî®ÂÖ≥ËÅîË¥¶Âè∑Âíå‰ªªËÅåÂÖ≥Á≥ªÔºåÂπ∂Êí§ÈîÄÁé∞ÊúâÁôªÂΩï‰ºöËØù„ÄÇ','HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:13.133',NULL,'2026-11-05 08:14:13.133',NULL),('01J00000000000000000000523','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000122','platform:dictionary:delete','delete','Âà†Èô§‰∏öÂä°Â≠óÂÖ∏','Áâ©ÁêÜÂà†Èô§‰∏öÂä°Â≠óÂÖ∏ÔºåÂπ∂Á∫ßËÅîÂà†Èô§ÂÖ∂ÂÖ®ÈÉ®Â≠óÂÖ∏È°πÔºõËØ•Êìç‰Ωú‰∏çÂèØÊÅ¢Â§ç„ÄÇ','HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:17.181',NULL,'2026-11-05 08:14:17.181',NULL),('01J00000000000000000000524','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000123','platform:dictionary-item:delete','delete','Âà†Èô§‰∏öÂä°Â≠óÂÖ∏È°π','Áâ©ÁêÜÂà†Èô§Âçï‰∏™Â≠óÂÖ∏È°πÔºõÂ∑≤ÂèëÂ∏ÉÂà∞‰∏öÂä°ÁöÑÂÄºÂª∫ËÆÆÂÅúÁî®ËÄåÈùûÂà†Èô§„ÄÇ','HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:17.181',NULL,'2026-11-05 08:14:17.181',NULL),('01J00000000000000000000601','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000600','platform:license:read','read','Êü•ÁúãÂïÜ‰∏öÊéàÊùÉ','Êü•ÁúãÈÉ®ÁΩ≤Ë∫´‰ªΩ„ÄÅÂïÜ‰∏öÊéàÊùÉÂèäÂØºÂÖ•ÂÆ°ËÆ°','LOW','DEFAULT','ACTIVE',1,'2026-11-05 08:14:17.258',NULL,'2026-11-05 08:14:17.258',NULL),('01J00000000000000000000602','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000600','platform:license:manage','manage','ÁÆ°ÁêÜÂïÜ‰∏öÊéàÊùÉ','ÂàùÂßãÂåñÈÉ®ÁΩ≤„ÄÅÂØºÂÖ•Á≠æÂêçËÆ∏ÂèØÂèäÊ∂àË¥πÊó∂Èó¥ÊÅ¢Â§çÂá≠ÊçÆ','HIGH','DEFAULT','ACTIVE',1,'2026-11-05 08:14:17.258',NULL,'2026-11-05 08:14:17.258',NULL);
/*!40000 ALTER TABLE `authz_permission` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `authz_policy_revision`
--

DROP TABLE IF EXISTS `authz_policy_revision`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `authz_policy_revision` (
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `revision` bigint unsigned NOT NULL DEFAULT '1',
  `changed_at` datetime(3) NOT NULL,
  `change_reason` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  PRIMARY KEY (`tenant_id`,`application_id`),
  KEY `fk_policy_revision_application` (`application_id`),
  CONSTRAINT `fk_policy_revision_application` FOREIGN KEY (`application_id`) REFERENCES `platform_application` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_policy_revision_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `authz_policy_revision`
--

LOCK TABLES `authz_policy_revision` WRITE;
/*!40000 ALTER TABLE `authz_policy_revision` DISABLE KEYS */;
INSERT INTO `authz_policy_revision` VALUES ('01J00000000000000000000000','01J00000000000000000000001',18,'2026-11-05 08:14:17.262','Êñ∞Â¢ûÂïÜ‰∏öÊéàÊùÉÁÆ°ÁêÜ');
/*!40000 ALTER TABLE `authz_policy_revision` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `authz_position_grant_template`
--

DROP TABLE IF EXISTS `authz_position_grant_template`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `authz_position_grant_template` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `code` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `name` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL,
  `description` varchar(1000) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `valid_from` datetime(3) DEFAULT NULL,
  `valid_until` datetime(3) DEFAULT NULL,
  `status` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_position_grant_template_code` (`tenant_id`,`code`),
  UNIQUE KEY `uq_position_grant_template_tenant_id` (`tenant_id`,`id`),
  KEY `idx_position_grant_template_status` (`tenant_id`,`status`,`valid_from`,`valid_until`),
  CONSTRAINT `fk_position_grant_template_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Reusable position-to-application-role authorization template.';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `authz_position_grant_template`
--

LOCK TABLES `authz_position_grant_template` WRITE;
/*!40000 ALTER TABLE `authz_position_grant_template` DISABLE KEYS */;
/*!40000 ALTER TABLE `authz_position_grant_template` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `authz_position_grant_template_assignment`
--

DROP TABLE IF EXISTS `authz_position_grant_template_assignment`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `authz_position_grant_template_assignment` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `position_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `template_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `valid_from` datetime(3) DEFAULT NULL,
  `valid_until` datetime(3) DEFAULT NULL,
  `status` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_position_grant_template_assignment` (`tenant_id`,`position_id`,`template_id`),
  UNIQUE KEY `uq_position_grant_template_assignment_tenant_id` (`tenant_id`,`id`),
  KEY `idx_position_grant_template_assignment_template` (`tenant_id`,`template_id`,`status`),
  KEY `idx_position_grant_template_assignment_position` (`tenant_id`,`position_id`,`status`,`valid_from`,`valid_until`),
  CONSTRAINT `fk_position_grant_template_assignment_position` FOREIGN KEY (`tenant_id`, `position_id`) REFERENCES `iam_position` (`tenant_id`, `id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_position_grant_template_assignment_template` FOREIGN KEY (`tenant_id`, `template_id`) REFERENCES `authz_position_grant_template` (`tenant_id`, `id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_position_grant_template_assignment_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Effective-dated assignments of authorization templates to organization positions.';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `authz_position_grant_template_assignment`
--

LOCK TABLES `authz_position_grant_template_assignment` WRITE;
/*!40000 ALTER TABLE `authz_position_grant_template_assignment` DISABLE KEYS */;
/*!40000 ALTER TABLE `authz_position_grant_template_assignment` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `authz_position_grant_template_role`
--

DROP TABLE IF EXISTS `authz_position_grant_template_role`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `authz_position_grant_template_role` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `template_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `role_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `scope_type` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT 'TENANT',
  `scope_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT '',
  `valid_from` datetime(3) DEFAULT NULL,
  `valid_until` datetime(3) DEFAULT NULL,
  `status` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_position_grant_template_role` (`tenant_id`,`template_id`,`application_id`,`role_id`,`scope_type`,`scope_id`),
  UNIQUE KEY `uq_position_grant_template_role_tenant_id` (`tenant_id`,`id`),
  KEY `idx_position_grant_template_role_application` (`tenant_id`,`application_id`,`status`),
  KEY `idx_position_grant_template_role_role` (`tenant_id`,`application_id`,`role_id`),
  CONSTRAINT `fk_position_grant_template_role_application` FOREIGN KEY (`tenant_id`, `application_id`) REFERENCES `platform_application` (`tenant_id`, `id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_position_grant_template_role_role` FOREIGN KEY (`tenant_id`, `application_id`, `role_id`) REFERENCES `authz_role` (`tenant_id`, `application_id`, `id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_position_grant_template_role_template` FOREIGN KEY (`tenant_id`, `template_id`) REFERENCES `authz_position_grant_template` (`tenant_id`, `id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_position_grant_template_role_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Application and role mappings contained in a position authorization template.';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `authz_position_grant_template_role`
--

LOCK TABLES `authz_position_grant_template_role` WRITE;
/*!40000 ALTER TABLE `authz_position_grant_template_role` DISABLE KEYS */;
/*!40000 ALTER TABLE `authz_position_grant_template_role` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `authz_resource`
--

DROP TABLE IF EXISTS `authz_resource`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `authz_resource` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `code` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `name` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL,
  `resource_type` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `attribute_schema` json DEFAULT NULL,
  `status` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_resource_code` (`application_id`,`code`),
  KEY `idx_resource_tenant` (`tenant_id`,`application_id`,`status`),
  CONSTRAINT `fk_authz_resource_application` FOREIGN KEY (`application_id`) REFERENCES `platform_application` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_authz_resource_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `authz_resource`
--

LOCK TABLES `authz_resource` WRITE;
/*!40000 ALTER TABLE `authz_resource` DISABLE KEYS */;
INSERT INTO `authz_resource` VALUES ('01J00000000000000000000010','01J00000000000000000000000','01J00000000000000000000001','user','Áî®Êà∑','API',NULL,'ACTIVE',1,'2026-11-05 08:14:06.090',NULL,'2026-11-05 08:14:06.090',NULL),('01J00000000000000000000011','01J00000000000000000000000','01J00000000000000000000001','account','Ë¥¶Âè∑','API',NULL,'ACTIVE',1,'2026-11-05 08:14:06.090',NULL,'2026-11-05 08:14:06.090',NULL),('01J00000000000000000000012','01J00000000000000000000000','01J00000000000000000000001','organization','ÁªÑÁªá','API',NULL,'ACTIVE',1,'2026-11-05 08:14:06.090',NULL,'2026-11-05 08:14:06.090',NULL),('01J00000000000000000000013','01J00000000000000000000000','01J00000000000000000000001','position','Â≤ó‰Ωç','API',NULL,'ACTIVE',1,'2026-11-05 08:14:06.090',NULL,'2026-11-05 08:14:06.090',NULL),('01J00000000000000000000014','01J00000000000000000000000','01J00000000000000000000001','membership','‰ªªËÅå','API',NULL,'ACTIVE',1,'2026-11-05 08:14:06.090',NULL,'2026-11-05 08:14:06.090',NULL),('01J00000000000000000000015','01J00000000000000000000000','01J00000000000000000000001','resource','ËµÑÊ∫êÂÆö‰πâ','API',NULL,'ACTIVE',1,'2026-11-05 08:14:06.090',NULL,'2026-11-05 08:14:06.090',NULL),('01J00000000000000000000016','01J00000000000000000000000','01J00000000000000000000001','permission','ÊùÉÈôêÁÇπ','API',NULL,'ACTIVE',1,'2026-11-05 08:14:06.090',NULL,'2026-11-05 08:14:06.090',NULL),('01J00000000000000000000017','01J00000000000000000000000','01J00000000000000000000001','role','ËßíËâ≤','API',NULL,'ACTIVE',1,'2026-11-05 08:14:06.090',NULL,'2026-11-05 08:14:06.090',NULL),('01J00000000000000000000018','01J00000000000000000000000','01J00000000000000000000001','role-binding','ËßíËâ≤ÁªëÂÆö','API',NULL,'ACTIVE',1,'2026-11-05 08:14:06.090',NULL,'2026-11-05 08:14:06.090',NULL),('01J00000000000000000000019','01J00000000000000000000000','01J00000000000000000000001','authorization','ÊéàÊùÉÂà§ÂÆö','API',NULL,'ACTIVE',1,'2026-11-05 08:14:06.090',NULL,'2026-11-05 08:14:06.090',NULL),('01J00000000000000000000020','01J00000000000000000000000','01J00000000000000000000001','audit','ÂÆ°ËÆ°Êó•Âøó','API',NULL,'ACTIVE',1,'2026-11-05 08:14:06.090',NULL,'2026-11-05 08:14:06.090',NULL),('01J00000000000000000000021','01J00000000000000000000000','01J00000000000000000000001','config-namespace','ÈÖçÁΩÆÂëΩÂêçÁ©∫Èó¥','API',NULL,'ACTIVE',1,'2026-11-05 08:14:06.090',NULL,'2026-11-05 08:14:06.090',NULL),('01J00000000000000000000022','01J00000000000000000000000','01J00000000000000000000001','config-item','ÈÖçÁΩÆÈ°π','API',NULL,'ACTIVE',1,'2026-11-05 08:14:06.090',NULL,'2026-11-05 08:14:06.090',NULL),('01J00000000000000000000023','01J00000000000000000000000','01J00000000000000000000001','config-release','ÈÖçÁΩÆÂèëÂ∏É','API',NULL,'ACTIVE',1,'2026-11-05 08:14:06.090',NULL,'2026-11-05 08:14:06.090',NULL),('01J00000000000000000000024','01J00000000000000000000000','01J00000000000000000000001','config','Â∑≤ÂèëÂ∏ÉÈÖçÁΩÆ','API',NULL,'ACTIVE',1,'2026-11-05 08:14:06.090',NULL,'2026-11-05 08:14:06.090',NULL),('01J00000000000000000000100','01J00000000000000000000000','01J00000000000000000000001','security-policy','ÁôªÂΩïÂÆâÂÖ®Á≠ñÁï•','API',NULL,'ACTIVE',1,'2026-11-05 08:14:07.151',NULL,'2026-11-05 08:14:07.151',NULL),('01J00000000000000000000101','01J00000000000000000000000','01J00000000000000000000001','locked-account','ÈîÅÂÆöË¥¶Âè∑','API',NULL,'ACTIVE',1,'2026-11-05 08:14:07.151',NULL,'2026-11-05 08:14:07.151',NULL),('01J00000000000000000000120','01J00000000000000000000000','01J00000000000000000000001','platform-setting','Âπ≥Âè∞Âü∫Á°ÄËÆæÁΩÆ','API',NULL,'ACTIVE',1,'2026-11-05 08:14:07.574',NULL,'2026-11-05 08:14:07.574',NULL),('01J00000000000000000000121','01J00000000000000000000000','01J00000000000000000000001','notification-setting','ÈÄöÁü•ËÆæÁΩÆ','API',NULL,'ACTIVE',1,'2026-11-05 08:14:07.574',NULL,'2026-11-05 08:14:07.574',NULL),('01J00000000000000000000122','01J00000000000000000000000','01J00000000000000000000001','dictionary','‰∏öÂä°Â≠óÂÖ∏','API',NULL,'ACTIVE',1,'2026-11-05 08:14:07.574',NULL,'2026-11-05 08:14:07.574',NULL),('01J00000000000000000000123','01J00000000000000000000000','01J00000000000000000000001','dictionary-item','‰∏öÂä°Â≠óÂÖ∏È°π','API',NULL,'ACTIVE',1,'2026-11-05 08:14:07.574',NULL,'2026-11-05 08:14:07.574',NULL),('01J00000000000000000000150','01J00000000000000000000000','01J00000000000000000000001','application','Êé•ÂÖ•Â∫îÁî®','API',NULL,'ACTIVE',1,'2026-11-05 08:14:07.952',NULL,'2026-11-05 08:14:07.952',NULL),('01J00000000000000000000151','01J00000000000000000000000','01J00000000000000000000001','application-environment','Â∫îÁî®ÁéØÂ¢É','API',NULL,'ACTIVE',1,'2026-11-05 08:14:07.952',NULL,'2026-11-05 08:14:07.952',NULL),('01J00000000000000000000152','01J00000000000000000000000','01J00000000000000000000001','oauth-client','OAuth ÂÆ¢Êà∑Á´Ø','API',NULL,'ACTIVE',1,'2026-11-05 08:14:07.952',NULL,'2026-11-05 08:14:07.952',NULL),('01J00000000000000000000153','01J00000000000000000000000','01J00000000000000000000001','oauth-client-credential','OAuth ÂÆ¢Êà∑Á´ØÂØÜÈí•','API',NULL,'ACTIVE',1,'2026-11-05 08:14:07.952',NULL,'2026-11-05 08:14:07.952',NULL),('01J00000000000000000000180','01J00000000000000000000000','01J00000000000000000000001','identity-provider','Â§ñÈÉ®Ë∫´‰ªΩÊèê‰æõÂïÜ','API',NULL,'ACTIVE',1,'2026-11-05 08:14:09.341',NULL,'2026-11-05 08:14:09.341',NULL),('01J00000000000000000000181','01J00000000000000000000000','01J00000000000000000000001','identity-binding','Â§ñÈÉ®Ë∫´‰ªΩÁªëÂÆö','API',NULL,'ACTIVE',1,'2026-11-05 08:14:09.341',NULL,'2026-11-05 08:14:09.341',NULL),('01J00000000000000000000182','01J00000000000000000000000','01J00000000000000000000001','oauth-client-post-logout-redirect-uri','ÁôªÂá∫ÂêéÂõûË∞ÉÂú∞ÂùÄ','API',NULL,'ACTIVE',1,'2026-11-05 08:14:09.341',NULL,'2026-11-05 08:14:09.341',NULL),('01J00000000000000000000183','01J00000000000000000000000','01J00000000000000000000001','oauth-client-jwk','OAuth ÂÆ¢Êà∑Á´ØÂÖ¨Èí•','API',NULL,'ACTIVE',1,'2026-11-05 08:14:09.341',NULL,'2026-11-05 08:14:09.341',NULL),('01J00000000000000000000192','01J00000000000000000000000','01J00000000000000000000001','platform-application-login-target','Â∫îÁî®ÁôªÂΩïÁõÆÊ†á','PLATFORM',NULL,'ACTIVE',1,'2026-11-05 08:14:11.724',NULL,'2026-11-05 08:14:11.724',NULL),('01J00000000000000000000193','01J00000000000000000000000','01J00000000000000000000001','platform-notification','Á´ôÂÜÖ‰ø°ÈÄöÁü•','PLATFORM',NULL,'ACTIVE',1,'2026-11-05 08:14:11.724',NULL,'2026-11-05 08:14:11.724',NULL),('01J00000000000000000000196','01J00000000000000000000000','01J00000000000000000000001','platform-file-task','Êñá‰ª∂‰∏éÂºÇÊ≠•‰ªªÂä°','PLATFORM',NULL,'ACTIVE',1,'2026-11-05 08:14:11.724',NULL,'2026-11-05 08:14:11.724',NULL),('01J00000000000000000000216','01J00000000000000000000000','01J00000000000000000000001','tenant-authorization-catalog-clone','ÁßüÊà∑ÊéàÊùÉÁõÆÂΩïÂÖãÈöÜ','API',NULL,'ACTIVE',1,'2026-11-05 08:14:17.024',NULL,'2026-11-05 08:14:17.024',NULL),('01J00000000000000000000302','01J00000000000000000000000','01J00000000000000000000001','contract-management-contract','ÂêàÂêåÁÆ°ÁêÜ','API',NULL,'ACTIVE',1,'2026-11-05 08:14:13.031',NULL,'2026-11-05 08:14:13.031',NULL),('01J00000000000000000000303','01J00000000000000000000000','01J00000000000000000000001','contract-management-approval','ÂêàÂêåÂÆ°Êâπ','API',NULL,'ACTIVE',1,'2026-11-05 08:14:13.031',NULL,'2026-11-05 08:14:13.031',NULL),('01J00000000000000000000304','01J00000000000000000000000','01J00000000000000000000001','contract-management-approval-rule','ÂêàÂêåÂÆ°ÊâπËßÑÂàô','API',NULL,'ACTIVE',1,'2026-11-05 08:14:13.031',NULL,'2026-11-05 08:14:13.031',NULL),('01J00000000000000000000600','01J00000000000000000000000','01J00000000000000000000001','commercial-license','ÂïÜ‰∏öÊéàÊùÉÁÆ°ÁêÜ','API','{}','ACTIVE',1,'2026-11-05 08:14:17.256',NULL,'2026-11-05 08:14:17.256',NULL);
/*!40000 ALTER TABLE `authz_resource` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `authz_role`
--

DROP TABLE IF EXISTS `authz_role`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `authz_role` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `code` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `name` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL,
  `role_type` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `description` varchar(1000) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `built_in` tinyint(1) NOT NULL DEFAULT '0',
  `status` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_role_code` (`tenant_id`,`application_id`,`code`),
  UNIQUE KEY `uq_authz_role_tenant_application_id` (`tenant_id`,`application_id`,`id`),
  KEY `idx_role_application` (`tenant_id`,`application_id`,`status`),
  KEY `fk_authz_role_application` (`application_id`),
  CONSTRAINT `fk_authz_role_application` FOREIGN KEY (`application_id`) REFERENCES `platform_application` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_authz_role_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `authz_role`
--

LOCK TABLES `authz_role` WRITE;
/*!40000 ALTER TABLE `authz_role` DISABLE KEYS */;
INSERT INTO `authz_role` VALUES ('01J00000000000000000000030','01J00000000000000000000000','01J00000000000000000000001','platform-super-admin','Âπ≥Âè∞Ë∂ÖÁ∫ßÁÆ°ÁêÜÂëò','PLATFORM','Êã•ÊúâÂü∫Á°ÄËÉΩÂäõÂπ≥Âè∞ÂÖ®ÈÉ® P0 ÊùÉÈôê„ÄÇ',1,'ACTIVE',1,'2026-11-05 08:14:06.114',NULL,'2026-11-05 08:14:06.114',NULL),('01J00000000000000000000031','01J00000000000000000000000','01J00000000000000000000001','platform-security-admin','Âπ≥Âè∞ÂÆâÂÖ®ÁÆ°ÁêÜÂëò','PLATFORM','Ë¥üË¥£Ë∫´‰ªΩ„ÄÅË¥¶Âè∑„ÄÅÁªÑÁªá‰∏éÊùÉÈôêÁÆ°ÁêÜ„ÄÇ',1,'ACTIVE',1,'2026-11-05 08:14:06.114',NULL,'2026-11-05 08:14:06.114',NULL),('01J00000000000000000000032','01J00000000000000000000000','01J00000000000000000000001','platform-audit-admin','Âπ≥Âè∞ÂÆ°ËÆ°ÁÆ°ÁêÜÂëò','PLATFORM','Ë¥üË¥£ÂÆ°ËÆ°Êü•ËØ¢ÂíåÂÆ°ËÆ°ÂØºÂá∫„ÄÇ',1,'ACTIVE',1,'2026-11-05 08:14:06.114',NULL,'2026-11-05 08:14:06.114',NULL),('01J00000000000000000000033','01J00000000000000000000000','01J00000000000000000000001','platform-user','ÊôÆÈÄöÁî®Êà∑','PLATFORM','Êñ∞Âª∫ÊôÆÈÄöÁî®Êà∑Ëá™Âä®ÁªëÂÆöÁöÑÂü∫Á°ÄËßíËâ≤ÔºõÈªòËÆ§‰∏çÂåÖÂê´Âπ≥Âè∞ÁÆ°ÁêÜÊùÉÈôê„ÄÇ',1,'ACTIVE',1,'2026-11-05 08:14:12.120',NULL,'2026-11-05 08:14:12.120',NULL);
/*!40000 ALTER TABLE `authz_role` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `authz_role_binding`
--

DROP TABLE IF EXISTS `authz_role_binding`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `authz_role_binding` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `role_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `subject_type` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `subject_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `scope_type` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `scope_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `valid_from` datetime(3) DEFAULT NULL,
  `valid_until` datetime(3) DEFAULT NULL,
  `status` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `grant_origin` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT 'MANUAL',
  `origin_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT '',
  `origin_item_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT '',
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_role_binding_origin` (`tenant_id`,`application_id`,`role_id`,`subject_type`,`subject_id`,`scope_type`,`scope_id`,`grant_origin`,`origin_id`,`origin_item_id`),
  KEY `idx_role_binding_subject` (`tenant_id`,`application_id`,`subject_type`,`subject_id`,`status`),
  KEY `fk_role_binding_application` (`application_id`),
  KEY `fk_role_binding_role` (`role_id`),
  KEY `idx_role_binding_origin` (`tenant_id`,`grant_origin`,`origin_id`,`status`),
  CONSTRAINT `fk_role_binding_application` FOREIGN KEY (`application_id`) REFERENCES `platform_application` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_role_binding_role` FOREIGN KEY (`role_id`) REFERENCES `authz_role` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_role_binding_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `authz_role_binding`
--

LOCK TABLES `authz_role_binding` WRITE;
/*!40000 ALTER TABLE `authz_role_binding` DISABLE KEYS */;
INSERT INTO `authz_role_binding` VALUES ('01M6NCCF26ZGZVJ9TG0QPA8F2K','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000030','USER','01M6NCCF26PJBZBZW1T4V0XAFQ','TENANT','',NULL,NULL,'ACTIVE','','','',1,'2026-11-05 08:14:40.710',NULL,'2026-11-05 08:14:40.710',NULL);
/*!40000 ALTER TABLE `authz_role_binding` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `authz_role_inheritance_mapping`
--

DROP TABLE IF EXISTS `authz_role_inheritance_mapping`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `authz_role_inheritance_mapping` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `source_application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `source_role_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `target_application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `target_role_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `scope_type` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT 'TENANT',
  `scope_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT '',
  `status` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT 'ACTIVE',
  `valid_from` datetime(3) DEFAULT NULL,
  `valid_until` datetime(3) DEFAULT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_role_inheritance_mapping` (`tenant_id`,`source_role_id`,`target_application_id`,`target_role_id`,`scope_type`,`scope_id`),
  KEY `idx_role_inheritance_source` (`tenant_id`,`source_role_id`,`status`),
  KEY `fk_role_inheritance_source_role` (`tenant_id`,`source_application_id`,`source_role_id`),
  KEY `fk_role_inheritance_target_role` (`tenant_id`,`target_application_id`,`target_role_id`),
  CONSTRAINT `fk_role_inheritance_source_role` FOREIGN KEY (`tenant_id`, `source_application_id`, `source_role_id`) REFERENCES `authz_role` (`tenant_id`, `application_id`, `id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_role_inheritance_target_role` FOREIGN KEY (`tenant_id`, `target_application_id`, `target_role_id`) REFERENCES `authz_role` (`tenant_id`, `application_id`, `id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_role_inheritance_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Platform role to subsystem role inheritance mappings.';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `authz_role_inheritance_mapping`
--

LOCK TABLES `authz_role_inheritance_mapping` WRITE;
/*!40000 ALTER TABLE `authz_role_inheritance_mapping` DISABLE KEYS */;
/*!40000 ALTER TABLE `authz_role_inheritance_mapping` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `authz_role_permission`
--

DROP TABLE IF EXISTS `authz_role_permission`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `authz_role_permission` (
  `role_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `permission_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `effect` varchar(16) COLLATE utf8mb4_unicode_ci NOT NULL,
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`role_id`,`permission_id`),
  KEY `fk_role_permission_permission` (`permission_id`),
  CONSTRAINT `fk_role_permission_permission` FOREIGN KEY (`permission_id`) REFERENCES `authz_permission` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_role_permission_role` FOREIGN KEY (`role_id`) REFERENCES `authz_role` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `authz_role_permission`
--

LOCK TABLES `authz_role_permission` WRITE;
/*!40000 ALTER TABLE `authz_role_permission` DISABLE KEYS */;
INSERT INTO `authz_role_permission` VALUES ('01J00000000000000000000030','01J00000000000000000000050','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000051','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000052','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000053','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000054','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000055','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000056','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000057','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000058','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000059','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000060','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000061','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000062','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000063','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000064','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000065','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000066','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000067','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000068','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000069','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000070','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000071','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000072','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000073','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000074','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000075','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000076','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000077','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000078','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000079','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000080','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000081','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000082','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000083','ALLOW','2026-11-05 08:14:06.126',NULL),('01J00000000000000000000030','01J00000000000000000000110','ALLOW','2026-11-05 08:14:07.170',NULL),('01J00000000000000000000030','01J00000000000000000000111','ALLOW','2026-11-05 08:14:07.170',NULL),('01J00000000000000000000030','01J00000000000000000000112','ALLOW','2026-11-05 08:14:07.170',NULL),('01J00000000000000000000030','01J00000000000000000000113','ALLOW','2026-11-05 08:14:07.170',NULL),('01J00000000000000000000030','01J00000000000000000000130','ALLOW','2026-11-05 08:14:07.606',NULL),('01J00000000000000000000030','01J00000000000000000000131','ALLOW','2026-11-05 08:14:07.606',NULL),('01J00000000000000000000030','01J00000000000000000000132','ALLOW','2026-11-05 08:14:07.606',NULL),('01J00000000000000000000030','01J00000000000000000000133','ALLOW','2026-11-05 08:14:07.606',NULL),('01J00000000000000000000030','01J00000000000000000000134','ALLOW','2026-11-05 08:14:07.606',NULL),('01J00000000000000000000030','01J00000000000000000000135','ALLOW','2026-11-05 08:14:07.606',NULL),('01J00000000000000000000030','01J00000000000000000000136','ALLOW','2026-11-05 08:14:07.606',NULL),('01J00000000000000000000030','01J00000000000000000000137','ALLOW','2026-11-05 08:14:07.606',NULL),('01J00000000000000000000030','01J00000000000000000000138','ALLOW','2026-11-05 08:14:07.606',NULL),('01J00000000000000000000030','01J00000000000000000000139','ALLOW','2026-11-05 08:14:07.606',NULL),('01J00000000000000000000030','01J00000000000000000000140','ALLOW','2026-11-05 08:14:07.933',NULL),('01J00000000000000000000030','01J00000000000000000000141','ALLOW','2026-11-05 08:14:07.933',NULL),('01J00000000000000000000030','01J00000000000000000000142','ALLOW','2026-11-05 08:14:07.933',NULL),('01J00000000000000000000030','01J00000000000000000000160','ALLOW','2026-11-05 08:14:07.959',NULL),('01J00000000000000000000030','01J00000000000000000000161','ALLOW','2026-11-05 08:14:07.959',NULL),('01J00000000000000000000030','01J00000000000000000000162','ALLOW','2026-11-05 08:14:07.959',NULL),('01J00000000000000000000030','01J00000000000000000000163','ALLOW','2026-11-05 08:14:07.959',NULL),('01J00000000000000000000030','01J00000000000000000000164','ALLOW','2026-11-05 08:14:07.959',NULL),('01J00000000000000000000030','01J00000000000000000000165','ALLOW','2026-11-05 08:14:07.959',NULL),('01J00000000000000000000030','01J00000000000000000000166','ALLOW','2026-11-05 08:14:07.959',NULL),('01J00000000000000000000030','01J00000000000000000000167','ALLOW','2026-11-05 08:14:07.959',NULL),('01J00000000000000000000030','01J00000000000000000000168','ALLOW','2026-11-05 08:14:07.959',NULL),('01J00000000000000000000030','01J00000000000000000000169','ALLOW','2026-11-05 08:14:07.959',NULL),('01J00000000000000000000030','01J00000000000000000000170','ALLOW','2026-11-05 08:14:07.959',NULL),('01J00000000000000000000030','01J00000000000000000000171','ALLOW','2026-11-05 08:14:07.959',NULL),('01J00000000000000000000030','01J00000000000000000000172','ALLOW','2026-11-05 08:14:07.959',NULL),('01J00000000000000000000030','01J00000000000000000000173','ALLOW','2026-11-05 08:14:07.959',NULL),('01J00000000000000000000030','01J00000000000000000000174','ALLOW','2026-11-05 08:14:13.364',NULL),('01J00000000000000000000030','01J00000000000000000000175','ALLOW','2026-11-05 08:14:14.457',NULL),('01J00000000000000000000030','01J00000000000000000000176','ALLOW','2026-11-05 08:14:14.457',NULL),('01J00000000000000000000030','01J00000000000000000000177','ALLOW','2026-11-05 08:14:14.772',NULL),('01J00000000000000000000030','01J00000000000000000000184','ALLOW','2026-11-05 08:14:09.360',NULL),('01J00000000000000000000030','01J00000000000000000000185','ALLOW','2026-11-05 08:14:09.360',NULL),('01J00000000000000000000030','01J00000000000000000000186','ALLOW','2026-11-05 08:14:09.360',NULL),('01J00000000000000000000030','01J00000000000000000000187','ALLOW','2026-11-05 08:14:09.360',NULL),('01J00000000000000000000030','01J00000000000000000000188','ALLOW','2026-11-05 08:14:09.360',NULL),('01J00000000000000000000030','01J00000000000000000000189','ALLOW','2026-11-05 08:14:09.360',NULL),('01J00000000000000000000030','01J00000000000000000000190','ALLOW','2026-11-05 08:14:09.360',NULL),('01J00000000000000000000030','01J00000000000000000000191','ALLOW','2026-11-05 08:14:09.360',NULL),('01J00000000000000000000030','01J00000000000000000000192','ALLOW','2026-11-05 08:14:11.755',NULL),('01J00000000000000000000030','01J00000000000000000000193','ALLOW','2026-11-05 08:14:11.755',NULL),('01J00000000000000000000030','01J00000000000000000000194','ALLOW','2026-11-05 08:14:11.755',NULL),('01J00000000000000000000030','01J00000000000000000000195','ALLOW','2026-11-05 08:14:11.755',NULL),('01J00000000000000000000030','01J00000000000000000000196','ALLOW','2026-11-05 08:14:11.755',NULL),('01J00000000000000000000030','01J00000000000000000000197','ALLOW','2026-11-05 08:14:11.755',NULL),('01J00000000000000000000030','01J00000000000000000000198','ALLOW','2026-11-05 08:14:11.755',NULL),('01J00000000000000000000030','01J00000000000000000000208','ALLOW','2026-11-05 08:14:11.755',NULL),('01J00000000000000000000030','01J00000000000000000000209','ALLOW','2026-11-05 08:14:11.755',NULL),('01J00000000000000000000030','01J00000000000000000000210','ALLOW','2026-11-05 08:14:11.755',NULL),('01J00000000000000000000030','01J00000000000000000000211','ALLOW','2026-11-05 08:14:11.755',NULL),('01J00000000000000000000030','01J00000000000000000000212','ALLOW','2026-11-05 08:14:11.755',NULL),('01J00000000000000000000030','01J00000000000000000000213','ALLOW','2026-11-05 08:14:11.755',NULL),('01J00000000000000000000030','01J00000000000000000000214','ALLOW','2026-11-05 08:14:11.755',NULL),('01J00000000000000000000030','01J00000000000000000000215','ALLOW','2026-11-05 08:14:11.755',NULL),('01J00000000000000000000030','01J00000000000000000000310','ALLOW','2026-11-05 08:14:13.050',NULL),('01J00000000000000000000030','01J00000000000000000000311','ALLOW','2026-11-05 08:14:13.050',NULL),('01J00000000000000000000030','01J00000000000000000000312','ALLOW','2026-11-05 08:14:13.050',NULL),('01J00000000000000000000030','01J00000000000000000000313','ALLOW','2026-11-05 08:14:13.050',NULL),('01J00000000000000000000030','01J00000000000000000000314','ALLOW','2026-11-05 08:14:13.050',NULL),('01J00000000000000000000030','01J00000000000000000000315','ALLOW','2026-11-05 08:14:13.050',NULL),('01J00000000000000000000030','01J00000000000000000000316','ALLOW','2026-11-05 08:14:13.050',NULL),('01J00000000000000000000030','01J00000000000000000000317','ALLOW','2026-11-05 08:14:13.050',NULL),('01J00000000000000000000030','01J00000000000000000000330','ALLOW','2026-11-05 08:14:13.144',NULL),('01J00000000000000000000030','01J00000000000000000000523','ALLOW','2026-11-05 08:14:17.183',NULL),('01J00000000000000000000030','01J00000000000000000000524','ALLOW','2026-11-05 08:14:17.183',NULL),('01J00000000000000000000030','01J00000000000000000000601','ALLOW','2026-11-05 08:14:17.260',NULL),('01J00000000000000000000030','01J00000000000000000000602','ALLOW','2026-11-05 08:14:17.260',NULL),('01J00000000000000000000031','01J00000000000000000000050','ALLOW','2026-11-05 08:14:06.136',NULL),('01J00000000000000000000031','01J00000000000000000000051','ALLOW','2026-11-05 08:14:06.136',NULL),('01J00000000000000000000031','01J00000000000000000000052','ALLOW','2026-11-05 08:14:06.136',NULL),('01J00000000000000000000031','01J00000000000000000000053','ALLOW','2026-11-05 08:14:06.136',NULL),('01J00000000000000000000031','01J00000000000000000000054','ALLOW','2026-11-05 08:14:06.136',NULL),('01J00000000000000000000031','01J00000000000000000000055','ALLOW','2026-11-05 08:14:06.136',NULL),('01J00000000000000000000031','01J00000000000000000000056','ALLOW','2026-11-05 08:14:06.136',NULL),('01J00000000000000000000031','01J00000000000000000000057','ALLOW','2026-11-05 08:14:06.136',NULL),('01J00000000000000000000031','01J00000000000000000000058','ALLOW','2026-11-05 08:14:06.136',NULL),('01J00000000000000000000031','01J00000000000000000000059','ALLOW','2026-11-05 08:14:06.136',NULL),('01J00000000000000000000031','01J00000000000000000000060','ALLOW','2026-11-05 08:14:06.136',NULL),('01J00000000000000000000031','01J00000000000000000000061','ALLOW','2026-11-05 08:14:06.136',NULL),('01J00000000000000000000031','01J00000000000000000000062','ALLOW','2026-11-05 08:14:06.136',NULL),('01J00000000000000000000031','01J00000000000000000000063','ALLOW','2026-11-05 08:14:06.136',NULL),('01J00000000000000000000031','01J00000000000000000000064','ALLOW','2026-11-05 08:14:06.136',NULL),('01J00000000000000000000031','01J00000000000000000000065','ALLOW','2026-11-05 08:14:06.136',NULL),('01J00000000000000000000031','01J00000000000000000000066','ALLOW','2026-11-05 08:14:06.136',NULL),('01J00000000000000000000031','01J00000000000000000000067','ALLOW','2026-11-05 08:14:06.136',NULL),('01J00000000000000000000031','01J00000000000000000000068','ALLOW','2026-11-05 08:14:06.136',NULL),('01J00000000000000000000031','01J00000000000000000000069','ALLOW','2026-11-05 08:14:06.136',NULL),('01J00000000000000000000031','01J00000000000000000000070','ALLOW','2026-11-05 08:14:06.136',NULL),('01J00000000000000000000031','01J00000000000000000000071','ALLOW','2026-11-05 08:14:06.136',NULL),('01J00000000000000000000031','01J00000000000000000000083','ALLOW','2026-11-05 08:14:06.136',NULL),('01J00000000000000000000031','01J00000000000000000000110','ALLOW','2026-11-05 08:14:07.170',NULL),('01J00000000000000000000031','01J00000000000000000000111','ALLOW','2026-11-05 08:14:07.170',NULL),('01J00000000000000000000031','01J00000000000000000000112','ALLOW','2026-11-05 08:14:07.170',NULL),('01J00000000000000000000031','01J00000000000000000000113','ALLOW','2026-11-05 08:14:07.170',NULL),('01J00000000000000000000031','01J00000000000000000000130','ALLOW','2026-11-05 08:14:07.606',NULL),('01J00000000000000000000031','01J00000000000000000000131','ALLOW','2026-11-05 08:14:07.606',NULL),('01J00000000000000000000031','01J00000000000000000000132','ALLOW','2026-11-05 08:14:07.606',NULL),('01J00000000000000000000031','01J00000000000000000000133','ALLOW','2026-11-05 08:14:07.606',NULL),('01J00000000000000000000031','01J00000000000000000000134','ALLOW','2026-11-05 08:14:07.606',NULL),('01J00000000000000000000031','01J00000000000000000000135','ALLOW','2026-11-05 08:14:07.606',NULL),('01J00000000000000000000031','01J00000000000000000000136','ALLOW','2026-11-05 08:14:07.606',NULL),('01J00000000000000000000031','01J00000000000000000000137','ALLOW','2026-11-05 08:14:07.606',NULL),('01J00000000000000000000031','01J00000000000000000000138','ALLOW','2026-11-05 08:14:07.606',NULL),('01J00000000000000000000031','01J00000000000000000000139','ALLOW','2026-11-05 08:14:07.606',NULL),('01J00000000000000000000031','01J00000000000000000000140','ALLOW','2026-11-05 08:14:07.933',NULL),('01J00000000000000000000031','01J00000000000000000000141','ALLOW','2026-11-05 08:14:07.933',NULL),('01J00000000000000000000031','01J00000000000000000000142','ALLOW','2026-11-05 08:14:07.933',NULL),('01J00000000000000000000031','01J00000000000000000000160','ALLOW','2026-11-05 08:14:07.959',NULL),('01J00000000000000000000031','01J00000000000000000000161','ALLOW','2026-11-05 08:14:07.959',NULL),('01J00000000000000000000031','01J00000000000000000000162','ALLOW','2026-11-05 08:14:07.959',NULL),('01J00000000000000000000031','01J00000000000000000000163','ALLOW','2026-11-05 08:14:07.959',NULL),('01J00000000000000000000031','01J00000000000000000000164','ALLOW','2026-11-05 08:14:07.959',NULL),('01J00000000000000000000031','01J00000000000000000000165','ALLOW','2026-11-05 08:14:07.959',NULL),('01J00000000000000000000031','01J00000000000000000000166','ALLOW','2026-11-05 08:14:07.959',NULL),('01J00000000000000000000031','01J00000000000000000000167','ALLOW','2026-11-05 08:14:07.959',NULL),('01J00000000000000000000031','01J00000000000000000000168','ALLOW','2026-11-05 08:14:07.959',NULL),('01J00000000000000000000031','01J00000000000000000000169','ALLOW','2026-11-05 08:14:07.959',NULL),('01J00000000000000000000031','01J00000000000000000000170','ALLOW','2026-11-05 08:14:07.959',NULL),('01J00000000000000000000031','01J00000000000000000000171','ALLOW','2026-11-05 08:14:07.959',NULL),('01J00000000000000000000031','01J00000000000000000000172','ALLOW','2026-11-05 08:14:07.959',NULL),('01J00000000000000000000031','01J00000000000000000000173','ALLOW','2026-11-05 08:14:07.959',NULL),('01J00000000000000000000031','01J00000000000000000000174','ALLOW','2026-11-05 08:14:13.364',NULL),('01J00000000000000000000031','01J00000000000000000000175','ALLOW','2026-11-05 08:14:14.457',NULL),('01J00000000000000000000031','01J00000000000000000000176','ALLOW','2026-11-05 08:14:14.457',NULL),('01J00000000000000000000031','01J00000000000000000000177','ALLOW','2026-11-05 08:14:14.772',NULL),('01J00000000000000000000031','01J00000000000000000000184','ALLOW','2026-11-05 08:14:09.360',NULL),('01J00000000000000000000031','01J00000000000000000000185','ALLOW','2026-11-05 08:14:09.360',NULL),('01J00000000000000000000031','01J00000000000000000000186','ALLOW','2026-11-05 08:14:09.360',NULL),('01J00000000000000000000031','01J00000000000000000000187','ALLOW','2026-11-05 08:14:09.360',NULL),('01J00000000000000000000031','01J00000000000000000000188','ALLOW','2026-11-05 08:14:09.360',NULL),('01J00000000000000000000031','01J00000000000000000000189','ALLOW','2026-11-05 08:14:09.360',NULL),('01J00000000000000000000031','01J00000000000000000000190','ALLOW','2026-11-05 08:14:09.360',NULL),('01J00000000000000000000031','01J00000000000000000000191','ALLOW','2026-11-05 08:14:09.360',NULL),('01J00000000000000000000031','01J00000000000000000000330','ALLOW','2026-11-05 08:14:13.144',NULL),('01J00000000000000000000031','01J00000000000000000000523','ALLOW','2026-11-05 08:14:17.183',NULL),('01J00000000000000000000031','01J00000000000000000000524','ALLOW','2026-11-05 08:14:17.183',NULL),('01J00000000000000000000032','01J00000000000000000000072','ALLOW','2026-11-05 08:14:06.151',NULL),('01J00000000000000000000032','01J00000000000000000000074','ALLOW','2026-11-05 08:14:06.151',NULL),('01J00000000000000000000033','01J00000000000000000000310','ALLOW','2026-11-05 08:14:13.058',NULL),('01J00000000000000000000033','01J00000000000000000000311','ALLOW','2026-11-05 08:14:13.058',NULL),('01J00000000000000000000033','01J00000000000000000000314','ALLOW','2026-11-05 08:14:13.058',NULL),('01J00000000000000000000033','01J00000000000000000000315','ALLOW','2026-11-05 08:14:13.058',NULL);
/*!40000 ALTER TABLE `authz_role_permission` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `authz_user_application_role`
--

DROP TABLE IF EXISTS `authz_user_application_role`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `authz_user_application_role` (
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `user_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `role_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`tenant_id`,`application_id`,`user_id`),
  KEY `idx_user_application_role_role` (`role_id`),
  KEY `fk_user_application_role_application` (`application_id`),
  KEY `fk_user_application_role_user` (`user_id`),
  CONSTRAINT `fk_user_application_role_application` FOREIGN KEY (`application_id`) REFERENCES `platform_application` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_user_application_role_role` FOREIGN KEY (`role_id`) REFERENCES `authz_role` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_user_application_role_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_user_application_role_user` FOREIGN KEY (`user_id`) REFERENCES `iam_user` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Legacy read-only compatibility table. New writes must use authz_role_binding.';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `authz_user_application_role`
--

LOCK TABLES `authz_user_application_role` WRITE;
/*!40000 ALTER TABLE `authz_user_application_role` DISABLE KEYS */;
/*!40000 ALTER TABLE `authz_user_application_role` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `authz_user_permission`
--

DROP TABLE IF EXISTS `authz_user_permission`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `authz_user_permission` (
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `user_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `permission_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`tenant_id`,`application_id`,`user_id`,`permission_id`),
  KEY `idx_user_permission_permission` (`permission_id`),
  KEY `fk_user_permission_application` (`application_id`),
  KEY `fk_user_permission_user` (`user_id`),
  CONSTRAINT `fk_user_permission_application` FOREIGN KEY (`application_id`) REFERENCES `platform_application` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_user_permission_permission` FOREIGN KEY (`permission_id`) REFERENCES `authz_permission` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_user_permission_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_user_permission_user` FOREIGN KEY (`user_id`) REFERENCES `iam_user` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Legacy read-only compatibility table. Direct permissions are represented by compatibility roles in the generic model.';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `authz_user_permission`
--

LOCK TABLES `authz_user_permission` WRITE;
/*!40000 ALTER TABLE `authz_user_permission` DISABLE KEYS */;
/*!40000 ALTER TABLE `authz_user_permission` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `cfg_item`
--

DROP TABLE IF EXISTS `cfg_item`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `cfg_item` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `namespace_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `config_key` varchar(255) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `value_type` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `value_text` text COLLATE utf8mb4_unicode_ci,
  `value_json` json DEFAULT NULL,
  `secret_ref` varchar(512) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `schema_json` json DEFAULT NULL,
  `description` varchar(1000) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `sensitive` tinyint(1) NOT NULL DEFAULT '0',
  `status` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_cfg_item_key` (`namespace_id`,`config_key`),
  CONSTRAINT `fk_cfg_item_namespace` FOREIGN KEY (`namespace_id`) REFERENCES `cfg_namespace` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `cfg_item`
--

LOCK TABLES `cfg_item` WRITE;
/*!40000 ALTER TABLE `cfg_item` DISABLE KEYS */;
/*!40000 ALTER TABLE `cfg_item` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `cfg_namespace`
--

DROP TABLE IF EXISTS `cfg_namespace`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `cfg_namespace` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `environment_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `name` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `display_name` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `description` varchar(1000) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `current_release_no` bigint unsigned NOT NULL DEFAULT '0',
  `status` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_cfg_namespace` (`tenant_id`,`application_id`,`environment_id`,`name`),
  KEY `fk_cfg_namespace_environment` (`environment_id`),
  KEY `fk_cfg_namespace_application` (`application_id`,`tenant_id`),
  CONSTRAINT `fk_cfg_namespace_application` FOREIGN KEY (`application_id`, `tenant_id`) REFERENCES `platform_application` (`id`, `tenant_id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_cfg_namespace_environment` FOREIGN KEY (`environment_id`) REFERENCES `platform_application_environment` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_cfg_namespace_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `cfg_namespace`
--

LOCK TABLES `cfg_namespace` WRITE;
/*!40000 ALTER TABLE `cfg_namespace` DISABLE KEYS */;
INSERT INTO `cfg_namespace` VALUES ('01J00000000000000000000090','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000002','platform.console','platform.console','Âü∫Á°ÄËÉΩÂäõÂπ≥Âè∞ÊéßÂà∂Âè∞ÈÖçÁΩÆÂëΩÂêçÁ©∫Èó¥„ÄÇ',0,'ACTIVE',1,'2026-11-05 08:14:06.174',NULL,'2026-11-05 08:14:06.174',NULL);
/*!40000 ALTER TABLE `cfg_namespace` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `cfg_release`
--

DROP TABLE IF EXISTS `cfg_release`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `cfg_release` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `namespace_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `release_no` bigint unsigned NOT NULL,
  `release_status` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `item_count` int unsigned NOT NULL,
  `checksum` binary(32) NOT NULL,
  `change_summary` varchar(1000) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `released_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `released_at` datetime(3) DEFAULT NULL,
  `rollback_from_release_no` bigint unsigned DEFAULT NULL,
  `created_at` datetime(3) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_cfg_release_no` (`namespace_id`,`release_no`),
  CONSTRAINT `fk_cfg_release_namespace` FOREIGN KEY (`namespace_id`) REFERENCES `cfg_namespace` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `cfg_release`
--

LOCK TABLES `cfg_release` WRITE;
/*!40000 ALTER TABLE `cfg_release` DISABLE KEYS */;
/*!40000 ALTER TABLE `cfg_release` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `cfg_release_item`
--

DROP TABLE IF EXISTS `cfg_release_item`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `cfg_release_item` (
  `release_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `config_key` varchar(255) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `value_type` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `value_text` text COLLATE utf8mb4_unicode_ci,
  `value_json` json DEFAULT NULL,
  `secret_ref` varchar(512) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `schema_json` json DEFAULT NULL,
  `sensitive` tinyint(1) NOT NULL DEFAULT '0',
  PRIMARY KEY (`release_id`,`config_key`),
  CONSTRAINT `fk_cfg_release_item_release` FOREIGN KEY (`release_id`) REFERENCES `cfg_release` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `cfg_release_item`
--

LOCK TABLES `cfg_release_item` WRITE;
/*!40000 ALTER TABLE `cfg_release_item` DISABLE KEYS */;
/*!40000 ALTER TABLE `cfg_release_item` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `credential_encryption_challenge`
--

DROP TABLE IF EXISTS `credential_encryption_challenge`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `credential_encryption_challenge` (
  `id_hash` binary(32) NOT NULL,
  `kid` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `purpose` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `resource_id` varchar(64) NOT NULL DEFAULT '',
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `binding_hash` binary(32) NOT NULL,
  `http_method` varchar(8) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `route_key` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `created_at` datetime(3) NOT NULL,
  `expires_at` datetime(3) NOT NULL,
  `consumed_at` datetime(3) DEFAULT NULL,
  PRIMARY KEY (`id_hash`),
  KEY `idx_credential_challenge_expiry` (`expires_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `credential_encryption_challenge`
--

LOCK TABLES `credential_encryption_challenge` WRITE;
/*!40000 ALTER TABLE `credential_encryption_challenge` DISABLE KEYS */;
INSERT INTO `credential_encryption_challenge` VALUES (_binary '#¥s/es¸ú\ÂΩ–Åv˝ü\˜¥¥UK™\\\Ù\„•B','6e07073779433a0e6d5d3737d1da9273777877056bf256b3f7e73b912057686d','LOGIN','',NULL,_binary 'Gªétå§\ÀbHGv∏\ı0Ø%\‹gBn∑•Rñ?ÊÇ´˛','POST','auth.login','2026-11-05 08:21:19.582','2026-11-05 08:22:19.582','2026-11-05 08:21:19.594'),(_binary '\ # \Â%‘è\Ì/r\‚6≠˘<ô\rãDäÉ,W£OF•|Ö','6e07073779433a0e6d5d3737d1da9273777877056bf256b3f7e73b912057686d','LOGIN','',NULL,_binary 'Gªétå§\ÀbHGv∏\ı0Ø%\‹gBn∑•Rñ?ÊÇ´˛','POST','auth.login','2026-11-05 08:21:18.496','2026-11-05 08:22:18.496','2026-11-05 08:21:18.537');
/*!40000 ALTER TABLE `credential_encryption_challenge` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `dict_dictionary`
--

DROP TABLE IF EXISTS `dict_dictionary`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `dict_dictionary` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `code` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `name` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `description` varchar(500) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '',
  `status` varchar(16) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT 'ACTIVE',
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_dict_dictionary_tenant_code` (`tenant_id`,`code`),
  KEY `idx_dict_dictionary_tenant_status` (`tenant_id`,`status`),
  CONSTRAINT `fk_dict_dictionary_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `dict_dictionary`
--

LOCK TABLES `dict_dictionary` WRITE;
/*!40000 ALTER TABLE `dict_dictionary` DISABLE KEYS */;
INSERT INTO `dict_dictionary` VALUES ('01J00000000000000000000530','01J00000000000000000000000','PERSONNEL_CHANGE_TYPE','‰∫∫ÂëòÂºÇÂä®Á±ªÂûã','‰∫∫ÂëòÂºÇÂä®‰∏≠ÂøÉÁöÑÂºÇÂä®Á±ªÂûãÊòæÁ§∫ÂêçÔºõitem_value ‰∏∫ÂêéÁ´ØÊµÅÁ®ãÂçèËÆÆÂÄºÔºå‰ªÖÂÖÅËÆ∏Ë∞ÉÊï¥ÊòæÁ§∫ÂêçÁß∞„ÄÅÊéíÂ∫è‰∏éÂêØÂÅúÔºå‰∏çÂæóÊñ∞Â¢ûÊàñÂà†Èô§ÂèñÂÄº„ÄÇ','ACTIVE',1,'2026-11-05 08:14:17.185',NULL,'2026-11-05 08:14:17.185',NULL),('01J00000000000000000000536','01J00000000000000000000000','CONTRACT_TYPE','ÂêàÂêåÁ±ªÂûã','ÂêàÂêåÁÆ°ÁêÜÊñ∞Âª∫ÂêàÂêåË°®ÂçïÁöÑÂêàÂêåÁ±ªÂûãÔºõÂèñÂÄºÂç≥‰∏öÂä°Â≠òÂÇ®ÂÄºÔºåÂèëÂ∏ÉÂêé‰∏çÂæóÊîπÂêç„ÄÇ','ACTIVE',1,'2026-11-05 08:14:17.193',NULL,'2026-11-05 08:14:17.193',NULL),('01J00000000000000000000537','01J00000000000000000000000','CONTRACT_SERVICE_TYPE','ÂêàÂêåÊúçÂä°Á±ªÂûã','ÂêàÂêåÊúçÂä°È°πÁöÑÊúçÂä°Á±ªÂûãÁõÆÂΩïÔºõÂèñÂÄºÂç≥‰∏öÂä°Â≠òÂÇ®ÂÄºÔºåÂèëÂ∏ÉÂêé‰∏çÂæóÊîπÂêç„ÄÇ','ACTIVE',1,'2026-11-05 08:14:17.193',NULL,'2026-11-05 08:14:17.193',NULL),('01J00000000000000000000538','01J00000000000000000000000','CONTRACT_SYSTEM_LEVEL','Á≥ªÁªüÁ≠âÁ∫ß','ÂêàÂêåÁ≥ªÁªü‰ø°ÊÅØÁöÑÁ≠â‰øùÁ≠âÁ∫ßÔºõÂèñÂÄºÂç≥‰∏öÂä°Â≠òÂÇ®ÂÄºÔºåÂèëÂ∏ÉÂêé‰∏çÂæóÊîπÂêç„ÄÇ','ACTIVE',1,'2026-11-05 08:14:17.193',NULL,'2026-11-05 08:14:17.193',NULL),('01J00000000000000000000539','01J00000000000000000000000','CUSTOMER_INDUSTRY','ÂÆ¢Êà∑Ë°å‰∏ö','ÂÆ¢Êà∑Êñ∞Âª∫‰∏éÁ≠õÈÄâÁöÑË°å‰∏öÁõÆÂΩïÔºõÂèñÂÄºÂç≥‰∏öÂä°Â≠òÂÇ®ÂÄºÔºåÂèëÂ∏ÉÂêé‰∏çÂæóÊîπÂêç„ÄÇ','ACTIVE',1,'2026-11-05 08:14:17.193',NULL,'2026-11-05 08:14:17.193',NULL);
/*!40000 ALTER TABLE `dict_dictionary` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `dict_item`
--

DROP TABLE IF EXISTS `dict_item`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `dict_item` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `dictionary_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `code` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `label` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `item_value` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `sort_order` int unsigned NOT NULL DEFAULT '0',
  `status` varchar(16) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT 'ACTIVE',
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_dict_item_dictionary_code` (`dictionary_id`,`code`),
  KEY `idx_dict_item_tenant_dictionary_status_sort` (`tenant_id`,`dictionary_id`,`status`,`sort_order`),
  CONSTRAINT `fk_dict_item_dictionary` FOREIGN KEY (`dictionary_id`) REFERENCES `dict_dictionary` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_dict_item_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `dict_item`
--

LOCK TABLES `dict_item` WRITE;
/*!40000 ALTER TABLE `dict_item` DISABLE KEYS */;
INSERT INTO `dict_item` VALUES ('01J00000000000000000000531','01J00000000000000000000000','01J00000000000000000000530','PROMOTION','ÊôãÂçá','PROMOTION',1,'ACTIVE',1,'2026-11-05 08:14:17.187',NULL,'2026-11-05 08:14:17.187',NULL),('01J00000000000000000000532','01J00000000000000000000000','01J00000000000000000000530','DEMOTION','ÈôçËÅå','DEMOTION',2,'ACTIVE',1,'2026-11-05 08:14:17.187',NULL,'2026-11-05 08:14:17.187',NULL),('01J00000000000000000000533','01J00000000000000000000000','01J00000000000000000000530','TRANSFER','Ë∞ÉÂ≤ó','TRANSFER',3,'ACTIVE',1,'2026-11-05 08:14:17.187',NULL,'2026-11-05 08:14:17.187',NULL),('01J00000000000000000000534','01J00000000000000000000000','01J00000000000000000000530','TERMINATION','Á¶ªËÅå','TERMINATION',4,'ACTIVE',1,'2026-11-05 08:14:17.187',NULL,'2026-11-05 08:14:17.187',NULL),('01J00000000000000000000535','01J00000000000000000000000','01J00000000000000000000530','REHIRE','Â§çËÅå','REHIRE',5,'ACTIVE',1,'2026-11-05 08:14:17.187',NULL,'2026-11-05 08:14:17.187',NULL),('01J00000000000000000000540','01J00000000000000000000000','01J00000000000000000000536','DIRECT','Áõ¥Á≠æ','Áõ¥Á≠æ',1,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000541','01J00000000000000000000000','01J00000000000000000000536','THIRD_PARTY','‰∏âÊñπ','‰∏âÊñπ',2,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000542','01J00000000000000000000000','01J00000000000000000000537','CLASSIFIED_PROTECTION','Á≠â‰øùÊµãËØÑ','Á≠â‰øùÊµãËØÑ',1,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000543','01J00000000000000000000000','01J00000000000000000000537','COMMERCIAL_CRYPTO','ÂïÜÁî®ÂØÜÁ†ÅÂ∫îÁî®ÂÆâÂÖ®ÊÄßËØÑ‰º∞','ÂïÜÁî®ÂØÜÁ†ÅÂ∫îÁî®ÂÆâÂÖ®ÊÄßËØÑ‰º∞',2,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000544','01J00000000000000000000000','01J00000000000000000000537','SOFTWARE_TEST','ËΩØ‰ª∂ÊµãËØï','ËΩØ‰ª∂ÊµãËØï',3,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000545','01J00000000000000000000000','01J00000000000000000000537','SOURCE_CODE_AUDIT','Ê∫ê‰ª£Á†ÅÂÆ°ËÆ°','Ê∫ê‰ª£Á†ÅÂÆ°ËÆ°',4,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000546','01J00000000000000000000000','01J00000000000000000000537','PENETRATION_TEST','Ê∏óÈÄèÊµãËØï','Ê∏óÈÄèÊµãËØï',5,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000547','01J00000000000000000000000','01J00000000000000000000537','VULNERABILITY_SCAN','ÊºèÊ¥ûÊâ´Êèè','ÊºèÊ¥ûÊâ´Êèè',6,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000548','01J00000000000000000000000','01J00000000000000000000537','APP_SECURITY_HARDENING','APPÂÆâÂÖ®Âä†Âõ∫','APPÂÆâÂÖ®Âä†Âõ∫',7,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000549','01J00000000000000000000000','01J00000000000000000000537','GO_LIVE_TEST','‰∏äÁ∫øÊµãËØï','‰∏äÁ∫øÊµãËØï',8,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000550','01J00000000000000000000000','01J00000000000000000000537','SECURITY_HARDENING','ÂÆâÂÖ®Âä†Âõ∫','ÂÆâÂÖ®Âä†Âõ∫',9,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000551','01J00000000000000000000000','01J00000000000000000000537','NETWORK_RISK_ASSESSMENT','ÁΩëÁªúÂÆâÂÖ®È£éÈô©ËØÑ‰º∞','ÁΩëÁªúÂÆâÂÖ®È£éÈô©ËØÑ‰º∞',10,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000552','01J00000000000000000000000','01J00000000000000000000537','GAP_ANALYSIS','Â∑ÆË∑ùÂàÜÊûê','Â∑ÆË∑ùÂàÜÊûê',11,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000553','01J00000000000000000000000','01J00000000000000000000537','DATA_CENTER_INSPECTION','Êú∫ÊàøÊ£ÄÊµã','Êú∫ÊàøÊ£ÄÊµã',12,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000554','01J00000000000000000000000','01J00000000000000000000537','NETWORK_PATROL','ÁΩëÁªúÂÆâÂÖ®Â∑°Ê£ÄÊúçÂä°','ÁΩëÁªúÂÆâÂÖ®Â∑°Ê£ÄÊúçÂä°',13,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000555','01J00000000000000000000000','01J00000000000000000000537','SECURITY_TRAINING','ÂÆâÂÖ®ÂüπËÆ≠','ÂÆâÂÖ®ÂüπËÆ≠',14,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000556','01J00000000000000000000000','01J00000000000000000000537','SECURITY_TEST','ÂÆâÂÖ®ÊÄßÊµãËØï','ÂÆâÂÖ®ÊÄßÊµãËØï',15,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000557','01J00000000000000000000000','01J00000000000000000000537','EMERGENCY_RESPONSE','Â∫îÊÄ•ÂìçÂ∫îÊúçÂä°','Â∫îÊÄ•ÂìçÂ∫îÊúçÂä°',16,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000558','01J00000000000000000000000','01J00000000000000000000537','ATTACK_DEFENSE_DRILL','ÁΩëÁªúÂÆâÂÖ®ÊîªÈò≤ÊºîÁªÉ','ÁΩëÁªúÂÆâÂÖ®ÊîªÈò≤ÊºîÁªÉ',17,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000559','01J00000000000000000000000','01J00000000000000000000537','SECURITY_OPERATION','ÂÆâÂÖ®ËøêÁª¥','ÂÆâÂÖ®ËøêÁª¥',18,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000560','01J00000000000000000000000','01J00000000000000000000537','MODULE_DEVELOPMENT','Ê®°ÂùóÂºÄÂèë','Ê®°ÂùóÂºÄÂèë',19,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000561','01J00000000000000000000000','01J00000000000000000000537','TECHNICAL_CONSULTING','ÊäÄÊúØÂí®ËØ¢','ÊäÄÊúØÂí®ËØ¢',20,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000562','01J00000000000000000000000','01J00000000000000000000538','LEVEL_1','‰∏ÄÁ∫ß','‰∏ÄÁ∫ß',1,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000563','01J00000000000000000000000','01J00000000000000000000538','LEVEL_2','‰∫åÁ∫ß','‰∫åÁ∫ß',2,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000564','01J00000000000000000000000','01J00000000000000000000538','LEVEL_3','‰∏âÁ∫ß','‰∏âÁ∫ß',3,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000565','01J00000000000000000000000','01J00000000000000000000538','LEVEL_4','ÂõõÁ∫ß','ÂõõÁ∫ß',4,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000566','01J00000000000000000000000','01J00000000000000000000539','FINANCE','ÈáëËûç','ÈáëËûç',1,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000567','01J00000000000000000000000','01J00000000000000000000539','GOVERNMENT','ÊîøÂ∫ú','ÊîøÂ∫ú',2,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000568','01J00000000000000000000000','01J00000000000000000000539','MEDICAL','ÂåªÁñó','ÂåªÁñó',3,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000569','01J00000000000000000000000','01J00000000000000000000539','EDUCATION','ÊïôËÇ≤','ÊïôËÇ≤',4,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000570','01J00000000000000000000000','01J00000000000000000000539','ENERGY','ËÉΩÊ∫ê','ËÉΩÊ∫ê',5,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000571','01J00000000000000000000000','01J00000000000000000000539','MANUFACTURING','Âà∂ÈÄ†','Âà∂ÈÄ†',6,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000572','01J00000000000000000000000','01J00000000000000000000539','SOFTWARE','ËΩØ‰ª∂','ËΩØ‰ª∂',7,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000573','01J00000000000000000000000','01J00000000000000000000539','INTERNET','‰∫íËÅîÁΩë','‰∫íËÅîÁΩë',8,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000574','01J00000000000000000000000','01J00000000000000000000539','TELECOM','ÈÄö‰ø°','ÈÄö‰ø°',9,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000575','01J00000000000000000000000','01J00000000000000000000539','LOGISTICS','Áâ©ÊµÅ','Áâ©ÊµÅ',10,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000576','01J00000000000000000000000','01J00000000000000000000539','TRANSPORTATION','‰∫§ÈÄö','‰∫§ÈÄö',11,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000577','01J00000000000000000000000','01J00000000000000000000539','CONSTRUCTION','Âª∫Á≠ë','Âª∫Á≠ë',12,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000578','01J00000000000000000000000','01J00000000000000000000539','REAL_ESTATE','ÊàøÂú∞‰∫ß','ÊàøÂú∞‰∫ß',13,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000579','01J00000000000000000000000','01J00000000000000000000539','RETAIL','Èõ∂ÂîÆ','Èõ∂ÂîÆ',14,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000580','01J00000000000000000000000','01J00000000000000000000539','SERVICE','ÊúçÂä°','ÊúçÂä°',15,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL),('01J00000000000000000000581','01J00000000000000000000000','01J00000000000000000000539','OTHER','ÂÖ∂‰ªñ','ÂÖ∂‰ªñ',16,'ACTIVE',1,'2026-11-05 08:14:17.197',NULL,'2026-11-05 08:14:17.197',NULL);
/*!40000 ALTER TABLE `dict_item` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `file_binding`
--

DROP TABLE IF EXISTS `file_binding`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `file_binding` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `file_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `resource_type` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `resource_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `binding_type` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `display_name` varchar(512) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `sort_order` int NOT NULL DEFAULT '0',
  `status` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_file_binding` (`application_id`,`resource_type`,`resource_id`,`file_id`,`binding_type`),
  KEY `idx_file_binding_resource` (`tenant_id`,`application_id`,`resource_type`,`resource_id`,`status`),
  KEY `fk_file_binding_file` (`file_id`),
  CONSTRAINT `fk_file_binding_application` FOREIGN KEY (`application_id`) REFERENCES `platform_application` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_file_binding_file` FOREIGN KEY (`file_id`) REFERENCES `file_object` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_file_binding_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `file_binding`
--

LOCK TABLES `file_binding` WRITE;
/*!40000 ALTER TABLE `file_binding` DISABLE KEYS */;
/*!40000 ALTER TABLE `file_binding` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `file_object`
--

DROP TABLE IF EXISTS `file_object`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `file_object` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `original_name` varchar(512) COLLATE utf8mb4_unicode_ci NOT NULL,
  `file_extension` varchar(32) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `media_type` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `classification` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `owner_user_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `owner_org_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `current_version_no` int unsigned NOT NULL DEFAULT '0',
  `current_version_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `status` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_file_app_time` (`tenant_id`,`application_id`,`created_at`),
  KEY `idx_file_owner` (`tenant_id`,`owner_user_id`,`created_at`),
  KEY `fk_file_object_application` (`application_id`),
  CONSTRAINT `fk_file_object_application` FOREIGN KEY (`application_id`) REFERENCES `platform_application` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_file_object_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `file_object`
--

LOCK TABLES `file_object` WRITE;
/*!40000 ALTER TABLE `file_object` DISABLE KEYS */;
/*!40000 ALTER TABLE `file_object` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `file_version`
--

DROP TABLE IF EXISTS `file_version`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `file_version` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `file_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `version_no` int unsigned NOT NULL,
  `storage_relative_path` varchar(1000) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `size_bytes` bigint unsigned NOT NULL,
  `sha256` binary(32) DEFAULT NULL,
  `media_type` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `original_name` varchar(512) COLLATE utf8mb4_unicode_ci NOT NULL,
  `uploader_user_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `upload_request_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `status` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `created_at` datetime(3) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_file_version` (`file_id`,`version_no`),
  UNIQUE KEY `uk_file_storage_path` (`storage_relative_path`),
  CONSTRAINT `fk_file_version_file` FOREIGN KEY (`file_id`) REFERENCES `file_object` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `file_version`
--

LOCK TABLES `file_version` WRITE;
/*!40000 ALTER TABLE `file_version` DISABLE KEYS */;
/*!40000 ALTER TABLE `file_version` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_account`
--

DROP TABLE IF EXISTS `iam_account`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_account` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `user_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `username` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `account_type` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `auth_source` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `locked_until` datetime(3) DEFAULT NULL,
  `last_login_at` datetime(3) DEFAULT NULL,
  `valid_until` datetime(3) DEFAULT NULL,
  `expiry_processed_at` datetime(3) DEFAULT NULL,
  `status` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `external_subject_id` varchar(255) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_account_tenant_id` (`tenant_id`,`id`),
  UNIQUE KEY `uk_account_username` (`tenant_id`,`username`),
  UNIQUE KEY `uk_account_external_subject` (`tenant_id`,`auth_source`,`external_subject_id`),
  KEY `idx_account_user` (`tenant_id`,`user_id`),
  KEY `idx_account_status` (`tenant_id`,`status`),
  KEY `fk_account_user` (`user_id`),
  KEY `idx_account_valid_until` (`tenant_id`,`status`,`valid_until`),
  KEY `idx_account_expiry_processing` (`tenant_id`,`status`,`valid_until`,`expiry_processed_at`),
  CONSTRAINT `fk_account_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_account_user` FOREIGN KEY (`user_id`) REFERENCES `iam_user` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_account_user_tenant` FOREIGN KEY (`tenant_id`, `user_id`) REFERENCES `iam_user` (`tenant_id`, `id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_account`
--

LOCK TABLES `iam_account` WRITE;
/*!40000 ALTER TABLE `iam_account` DISABLE KEYS */;
INSERT INTO `iam_account` VALUES ('01M6NCCF2679YEYAY2XJYE1CCK','01J00000000000000000000000','01M6NCCF26PJBZBZW1T4V0XAFQ','admin','HUMAN','LOCAL',NULL,'2026-11-05 08:21:19.000',NULL,NULL,'ACTIVE',1,'2026-11-05 08:14:40.710',NULL,'2026-11-05 08:21:19.000',NULL,NULL);
/*!40000 ALTER TABLE `iam_account` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_bootstrap_state`
--

DROP TABLE IF EXISTS `iam_bootstrap_state`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_bootstrap_state` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `first_super_admin_user_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `first_super_admin_account_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `initialized_at` datetime(3) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_iam_bootstrap_state_tenant` (`tenant_id`),
  UNIQUE KEY `uk_iam_bootstrap_state_account` (`first_super_admin_account_id`),
  KEY `idx_iam_bootstrap_state_user` (`first_super_admin_user_id`),
  CONSTRAINT `fk_iam_bootstrap_state_account` FOREIGN KEY (`first_super_admin_account_id`) REFERENCES `iam_account` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_iam_bootstrap_state_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_iam_bootstrap_state_user` FOREIGN KEY (`first_super_admin_user_id`) REFERENCES `iam_user` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_bootstrap_state`
--

LOCK TABLES `iam_bootstrap_state` WRITE;
/*!40000 ALTER TABLE `iam_bootstrap_state` DISABLE KEYS */;
INSERT INTO `iam_bootstrap_state` VALUES ('01M6NCCF26RKGA1C1WX7NY698Z','01J00000000000000000000000','01M6NCCF26PJBZBZW1T4V0XAFQ','01M6NCCF2679YEYAY2XJYE1CCK','2026-11-05 08:14:40.710');
/*!40000 ALTER TABLE `iam_bootstrap_state` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_dingtalk_qr_login_state`
--

DROP TABLE IF EXISTS `iam_dingtalk_qr_login_state`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_dingtalk_qr_login_state` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `provider_code` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `state_hash` binary(32) NOT NULL,
  `payload_ciphertext` blob NOT NULL,
  `created_at` datetime(3) NOT NULL,
  `expires_at` datetime(3) NOT NULL,
  `consumed_at` datetime(3) DEFAULT NULL,
  `status` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_dingtalk_qr_login_state_hash` (`state_hash`),
  KEY `idx_dingtalk_qr_login_state_expiry` (`status`,`expires_at`),
  KEY `idx_dingtalk_qr_login_state_tenant_provider` (`tenant_id`,`provider_code`,`status`,`expires_at`),
  CONSTRAINT `fk_dingtalk_qr_login_state_provider` FOREIGN KEY (`tenant_id`, `provider_code`) REFERENCES `iam_federated_identity_provider` (`tenant_id`, `provider_code`) ON DELETE RESTRICT,
  CONSTRAINT `fk_dingtalk_qr_login_state_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_dingtalk_qr_login_state`
--

LOCK TABLES `iam_dingtalk_qr_login_state` WRITE;
/*!40000 ALTER TABLE `iam_dingtalk_qr_login_state` DISABLE KEYS */;
/*!40000 ALTER TABLE `iam_dingtalk_qr_login_state` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_external_customer_binding`
--

DROP TABLE IF EXISTS `iam_external_customer_binding`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_external_customer_binding` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `identity_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_code` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `customer_ref_digest` binary(32) NOT NULL,
  `customer_ref_cipher` varbinary(256) NOT NULL,
  `status` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_customer_binding_identity` (`tenant_id`,`identity_id`,`application_code`),
  UNIQUE KEY `uk_customer_binding_customer` (`tenant_id`,`customer_ref_digest`),
  KEY `idx_customer_binding_status` (`tenant_id`,`application_code`,`status`,`updated_at`),
  KEY `fk_customer_binding_identity` (`identity_id`),
  CONSTRAINT `fk_customer_binding_identity` FOREIGN KEY (`identity_id`) REFERENCES `iam_external_identity` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_customer_binding_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `chk_customer_binding_application` CHECK ((`application_code` = _utf8mb4'customer_portal')),
  CONSTRAINT `chk_customer_binding_status` CHECK ((`status` in (_utf8mb4'ACTIVE',_utf8mb4'DISABLED')))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Platform-held external customer binding; SM3 digest for lookup, AES-GCM ciphertext for controlled emission.';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_external_customer_binding`
--

LOCK TABLES `iam_external_customer_binding` WRITE;
/*!40000 ALTER TABLE `iam_external_customer_binding` DISABLE KEYS */;
/*!40000 ALTER TABLE `iam_external_customer_binding` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_external_identity`
--

DROP TABLE IF EXISTS `iam_external_identity`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_external_identity` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `platform_user_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `account_no` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `login_account_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `email_digest` binary(32) DEFAULT NULL,
  `mobile_digest` binary(32) DEFAULT NULL,
  `status` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `activated_at` datetime(3) DEFAULT NULL,
  `disabled_at` datetime(3) DEFAULT NULL,
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_external_identity_subject` (`tenant_id`,`platform_user_id`),
  UNIQUE KEY `uk_external_identity_account_no` (`tenant_id`,`account_no`),
  UNIQUE KEY `uk_external_identity_login_account` (`tenant_id`,`login_account_id`),
  UNIQUE KEY `uk_external_identity_email` (`tenant_id`,`email_digest`),
  UNIQUE KEY `uk_external_identity_mobile` (`tenant_id`,`mobile_digest`),
  KEY `idx_external_identity_status` (`tenant_id`,`status`,`updated_at`),
  CONSTRAINT `fk_external_identity_login_account` FOREIGN KEY (`tenant_id`, `login_account_id`) REFERENCES `iam_account` (`tenant_id`, `id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_external_identity_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_external_identity_user` FOREIGN KEY (`tenant_id`, `platform_user_id`) REFERENCES `iam_user` (`tenant_id`, `id`) ON DELETE RESTRICT,
  CONSTRAINT `chk_external_identity_locator` CHECK (((`email_digest` is not null) or (`mobile_digest` is not null))),
  CONSTRAINT `chk_external_identity_status` CHECK ((`status` in (_ascii'PENDING_ACTIVATION',_ascii'ACTIVE',_ascii'DISABLED')))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Credential-free external customer identity reservation; activation remains owned by the platform account lifecycle.';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_external_identity`
--

LOCK TABLES `iam_external_identity` WRITE;
/*!40000 ALTER TABLE `iam_external_identity` DISABLE KEYS */;
/*!40000 ALTER TABLE `iam_external_identity` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_external_identity_idempotency`
--

DROP TABLE IF EXISTS `iam_external_identity_idempotency`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_external_identity_idempotency` (
  `id` char(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `oauth_client_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `operation` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `idempotency_key` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `request_hash` binary(32) NOT NULL,
  `resource_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `result_json` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL,
  `created_at` datetime(3) NOT NULL,
  `completed_at` datetime(3) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_external_identity_idempotency` (`tenant_id`,`oauth_client_id`,`operation`,`idempotency_key`),
  KEY `idx_external_identity_idempotency_resource` (`tenant_id`,`resource_id`),
  KEY `fk_external_identity_idempotency_client` (`oauth_client_id`),
  KEY `fk_external_identity_idempotency_resource` (`resource_id`),
  CONSTRAINT `fk_external_identity_idempotency_client` FOREIGN KEY (`oauth_client_id`) REFERENCES `platform_oauth_client` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_external_identity_idempotency_resource` FOREIGN KEY (`resource_id`) REFERENCES `iam_external_identity` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_external_identity_idempotency_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `chk_external_identity_idempotency_operation` CHECK ((`operation` in (_utf8mb4'PROVISION',_utf8mb4'ASSIGN_ROLE',_utf8mb4'REVOKE_ROLE',_utf8mb4'BIND',_utf8mb4'DISABLE_BIND')))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Stable application-bound replay result for external identity and role writes.';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_external_identity_idempotency`
--

LOCK TABLES `iam_external_identity_idempotency` WRITE;
/*!40000 ALTER TABLE `iam_external_identity_idempotency` DISABLE KEYS */;
/*!40000 ALTER TABLE `iam_external_identity_idempotency` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_external_identity_nonce_replay`
--

DROP TABLE IF EXISTS `iam_external_identity_nonce_replay`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_external_identity_nonce_replay` (
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `nonce_hash` binary(32) NOT NULL,
  `expires_at` datetime(3) NOT NULL,
  `created_at` datetime(3) NOT NULL,
  PRIMARY KEY (`tenant_id`,`nonce_hash`),
  KEY `idx_external_identity_nonce_expiry` (`expires_at`),
  CONSTRAINT `fk_external_identity_nonce_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Cross-instance replay guard for external identity management requests.';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_external_identity_nonce_replay`
--

LOCK TABLES `iam_external_identity_nonce_replay` WRITE;
/*!40000 ALTER TABLE `iam_external_identity_nonce_replay` DISABLE KEYS */;
/*!40000 ALTER TABLE `iam_external_identity_nonce_replay` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_federated_identity_binding`
--

DROP TABLE IF EXISTS `iam_federated_identity_binding`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_federated_identity_binding` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `provider_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `user_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `subject_hash` binary(32) NOT NULL,
  `bound_at` datetime(3) NOT NULL,
  `unbound_at` datetime(3) DEFAULT NULL,
  `status` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_federated_identity_subject` (`tenant_id`,`provider_id`,`subject_hash`),
  KEY `idx_federated_identity_user` (`tenant_id`,`user_id`,`status`),
  KEY `fk_federated_identity_binding_provider` (`provider_id`),
  KEY `fk_federated_identity_binding_user` (`user_id`),
  CONSTRAINT `fk_federated_identity_binding_provider` FOREIGN KEY (`provider_id`) REFERENCES `iam_federated_identity_provider` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_federated_identity_binding_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_federated_identity_binding_user` FOREIGN KEY (`user_id`) REFERENCES `iam_user` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_federated_identity_binding`
--

LOCK TABLES `iam_federated_identity_binding` WRITE;
/*!40000 ALTER TABLE `iam_federated_identity_binding` DISABLE KEYS */;
/*!40000 ALTER TABLE `iam_federated_identity_binding` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_federated_identity_provider`
--

DROP TABLE IF EXISTS `iam_federated_identity_provider`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_federated_identity_provider` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `provider_code` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `provider_type` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `issuer` varchar(2048) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `client_id` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL,
  `callback_uri` varchar(2048) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL,
  `authorization_scopes` json DEFAULT NULL,
  `client_secret_ciphertext` blob,
  `client_secret_updated_at` datetime(3) DEFAULT NULL,
  `display_name` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `status` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `created_at` datetime(3) NOT NULL,
  `updated_at` datetime(3) NOT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_federated_identity_provider_code` (`tenant_id`,`provider_code`),
  UNIQUE KEY `uk_federated_identity_provider_issuer` (`tenant_id`,`issuer`),
  CONSTRAINT `fk_federated_identity_provider_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_federated_identity_provider`
--

LOCK TABLES `iam_federated_identity_provider` WRITE;
/*!40000 ALTER TABLE `iam_federated_identity_provider` DISABLE KEYS */;
/*!40000 ALTER TABLE `iam_federated_identity_provider` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_federated_login_state`
--

DROP TABLE IF EXISTS `iam_federated_login_state`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_federated_login_state` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `provider_code` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `state_hash` binary(32) NOT NULL,
  `payload_ciphertext` blob NOT NULL,
  `created_at` datetime(3) NOT NULL,
  `expires_at` datetime(3) NOT NULL,
  `consumed_at` datetime(3) DEFAULT NULL,
  `status` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_federated_login_state_hash` (`state_hash`),
  KEY `idx_federated_login_state_expiry` (`status`,`expires_at`),
  KEY `idx_federated_login_state_tenant_provider` (`tenant_id`,`provider_code`,`status`,`expires_at`),
  CONSTRAINT `fk_federated_login_state_provider` FOREIGN KEY (`tenant_id`, `provider_code`) REFERENCES `iam_federated_identity_provider` (`tenant_id`, `provider_code`) ON DELETE RESTRICT,
  CONSTRAINT `fk_federated_login_state_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_federated_login_state`
--

LOCK TABLES `iam_federated_login_state` WRITE;
/*!40000 ALTER TABLE `iam_federated_login_state` DISABLE KEYS */;
/*!40000 ALTER TABLE `iam_federated_login_state` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_membership`
--

DROP TABLE IF EXISTS `iam_membership`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_membership` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `user_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `org_unit_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `position_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `membership_type` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `is_primary` tinyint(1) NOT NULL DEFAULT '0',
  `inherit_authorization` tinyint(1) NOT NULL DEFAULT '1',
  `valid_from` datetime(3) DEFAULT NULL,
  `valid_until` datetime(3) DEFAULT NULL,
  `status` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_membership` (`tenant_id`,`user_id`,`org_unit_id`,`position_id`,`membership_type`),
  UNIQUE KEY `uq_membership_tenant_id` (`tenant_id`,`id`),
  KEY `idx_membership_user` (`tenant_id`,`user_id`,`status`),
  KEY `idx_membership_org` (`tenant_id`,`org_unit_id`,`status`),
  KEY `fk_membership_user` (`user_id`),
  KEY `fk_membership_org` (`org_unit_id`),
  KEY `fk_membership_position` (`position_id`),
  KEY `idx_membership_tenant_org_position` (`tenant_id`,`org_unit_id`,`position_id`),
  CONSTRAINT `fk_membership_org` FOREIGN KEY (`org_unit_id`) REFERENCES `iam_org_unit` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_membership_org_tenant` FOREIGN KEY (`tenant_id`, `org_unit_id`) REFERENCES `iam_org_unit` (`tenant_id`, `id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_membership_position` FOREIGN KEY (`position_id`) REFERENCES `iam_position` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_membership_position_org_tenant` FOREIGN KEY (`tenant_id`, `org_unit_id`, `position_id`) REFERENCES `iam_position` (`tenant_id`, `org_unit_id`, `id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_membership_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_membership_user` FOREIGN KEY (`user_id`) REFERENCES `iam_user` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_membership_user_tenant` FOREIGN KEY (`tenant_id`, `user_id`) REFERENCES `iam_user` (`tenant_id`, `id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_membership`
--

LOCK TABLES `iam_membership` WRITE;
/*!40000 ALTER TABLE `iam_membership` DISABLE KEYS */;
INSERT INTO `iam_membership` VALUES ('01M6NCCF26CKFSAZM1J1P6N9R0','01J00000000000000000000000','01M6NCCF26PJBZBZW1T4V0XAFQ','01J00000000000000000000003','01J00000000000000000000400','PRIMARY',1,1,NULL,NULL,'ACTIVE',1,'2026-11-05 08:14:40.710',NULL,'2026-11-05 08:14:40.710',NULL);
/*!40000 ALTER TABLE `iam_membership` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_mfa_challenge`
--

DROP TABLE IF EXISTS `iam_mfa_challenge`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_mfa_challenge` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `account_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `factor_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `challenge_hash` binary(32) NOT NULL,
  `attempt_count` smallint unsigned NOT NULL DEFAULT '0',
  `max_attempts` smallint unsigned NOT NULL,
  `created_at` datetime(3) NOT NULL,
  `expires_at` datetime(3) NOT NULL,
  `verified_at` datetime(3) DEFAULT NULL,
  `status` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_mfa_challenge_hash` (`challenge_hash`),
  KEY `idx_mfa_challenge_account` (`tenant_id`,`account_id`,`status`,`expires_at`),
  KEY `fk_mfa_challenge_account` (`account_id`),
  KEY `fk_mfa_challenge_factor` (`factor_id`),
  CONSTRAINT `fk_mfa_challenge_account` FOREIGN KEY (`account_id`) REFERENCES `iam_account` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_mfa_challenge_factor` FOREIGN KEY (`factor_id`) REFERENCES `iam_mfa_totp_factor` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_mfa_challenge_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_mfa_challenge`
--

LOCK TABLES `iam_mfa_challenge` WRITE;
/*!40000 ALTER TABLE `iam_mfa_challenge` DISABLE KEYS */;
/*!40000 ALTER TABLE `iam_mfa_challenge` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_mfa_login_pre_auth`
--

DROP TABLE IF EXISTS `iam_mfa_login_pre_auth`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_mfa_login_pre_auth` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `account_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `credential_hash` binary(32) NOT NULL,
  `attempt_count` smallint unsigned NOT NULL DEFAULT '0',
  `max_attempts` smallint unsigned NOT NULL,
  `created_at` datetime(3) NOT NULL,
  `expires_at` datetime(3) NOT NULL,
  `consumed_at` datetime(3) DEFAULT NULL,
  `status` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_mfa_login_pre_auth_credential_hash` (`credential_hash`),
  KEY `idx_mfa_login_pre_auth_account` (`tenant_id`,`account_id`,`status`,`expires_at`),
  KEY `fk_mfa_login_pre_auth_account` (`account_id`),
  CONSTRAINT `fk_mfa_login_pre_auth_account` FOREIGN KEY (`account_id`) REFERENCES `iam_account` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_mfa_login_pre_auth_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_mfa_login_pre_auth`
--

LOCK TABLES `iam_mfa_login_pre_auth` WRITE;
/*!40000 ALTER TABLE `iam_mfa_login_pre_auth` DISABLE KEYS */;
/*!40000 ALTER TABLE `iam_mfa_login_pre_auth` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_mfa_recovery_code`
--

DROP TABLE IF EXISTS `iam_mfa_recovery_code`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_mfa_recovery_code` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `factor_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `code_hash` binary(32) NOT NULL,
  `created_at` datetime(3) NOT NULL,
  `consumed_at` datetime(3) DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_mfa_recovery_code_hash` (`factor_id`,`code_hash`),
  KEY `idx_mfa_recovery_code_factor` (`tenant_id`,`factor_id`,`consumed_at`),
  CONSTRAINT `fk_mfa_recovery_code_factor` FOREIGN KEY (`factor_id`) REFERENCES `iam_mfa_totp_factor` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_mfa_recovery_code_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_mfa_recovery_code`
--

LOCK TABLES `iam_mfa_recovery_code` WRITE;
/*!40000 ALTER TABLE `iam_mfa_recovery_code` DISABLE KEYS */;
/*!40000 ALTER TABLE `iam_mfa_recovery_code` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_mfa_totp_factor`
--

DROP TABLE IF EXISTS `iam_mfa_totp_factor`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_mfa_totp_factor` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `account_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `display_name` varchar(128) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `secret_ciphertext` varbinary(1024) NOT NULL,
  `enrolled_at` datetime(3) DEFAULT NULL,
  `last_used_at` datetime(3) DEFAULT NULL,
  `last_accepted_counter` bigint unsigned DEFAULT NULL,
  `disabled_at` datetime(3) DEFAULT NULL,
  `expires_at` datetime(3) NOT NULL,
  `status` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `created_at` datetime(3) NOT NULL,
  `updated_at` datetime(3) NOT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  PRIMARY KEY (`id`),
  KEY `idx_mfa_totp_factor_account` (`tenant_id`,`account_id`,`status`),
  KEY `fk_mfa_totp_factor_account` (`account_id`),
  CONSTRAINT `fk_mfa_totp_factor_account` FOREIGN KEY (`account_id`) REFERENCES `iam_account` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_mfa_totp_factor_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_mfa_totp_factor`
--

LOCK TABLES `iam_mfa_totp_factor` WRITE;
/*!40000 ALTER TABLE `iam_mfa_totp_factor` DISABLE KEYS */;
/*!40000 ALTER TABLE `iam_mfa_totp_factor` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_oidc_user_consent`
--

DROP TABLE IF EXISTS `iam_oidc_user_consent`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_oidc_user_consent` (
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `user_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `oauth_client_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `scope` varchar(2048) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `granted_at` datetime(3) DEFAULT NULL,
  `revoked_at` datetime(3) DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `status` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  PRIMARY KEY (`tenant_id`,`user_id`,`oauth_client_id`),
  KEY `idx_oidc_user_consent_client` (`tenant_id`,`oauth_client_id`,`status`),
  KEY `fk_oidc_user_consent_user` (`user_id`),
  KEY `fk_oidc_user_consent_client` (`oauth_client_id`),
  CONSTRAINT `fk_oidc_user_consent_client` FOREIGN KEY (`oauth_client_id`) REFERENCES `platform_oauth_client` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_oidc_user_consent_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_oidc_user_consent_user` FOREIGN KEY (`user_id`) REFERENCES `iam_user` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_oidc_user_consent`
--

LOCK TABLES `iam_oidc_user_consent` WRITE;
/*!40000 ALTER TABLE `iam_oidc_user_consent` DISABLE KEYS */;
/*!40000 ALTER TABLE `iam_oidc_user_consent` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_org_unit`
--

DROP TABLE IF EXISTS `iam_org_unit`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_org_unit` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `parent_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `code` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `name` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL,
  `org_type` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `path` varchar(2048) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `depth` int unsigned NOT NULL,
  `leader_user_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `sort_order` int NOT NULL DEFAULT '0',
  `status` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_org_code` (`tenant_id`,`code`),
  UNIQUE KEY `uq_org_tenant_id` (`tenant_id`,`id`),
  KEY `idx_org_parent` (`tenant_id`,`parent_id`,`status`),
  KEY `idx_org_path` (`tenant_id`,`path`(191)),
  KEY `fk_org_parent` (`parent_id`),
  KEY `idx_org_tenant_leader` (`tenant_id`,`leader_user_id`),
  CONSTRAINT `fk_org_leader_tenant` FOREIGN KEY (`tenant_id`, `leader_user_id`) REFERENCES `iam_user` (`tenant_id`, `id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_org_parent` FOREIGN KEY (`parent_id`) REFERENCES `iam_org_unit` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_org_parent_tenant` FOREIGN KEY (`tenant_id`, `parent_id`) REFERENCES `iam_org_unit` (`tenant_id`, `id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_org_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_org_unit`
--

LOCK TABLES `iam_org_unit` WRITE;
/*!40000 ALTER TABLE `iam_org_unit` DISABLE KEYS */;
INSERT INTO `iam_org_unit` VALUES ('01J00000000000000000000003','01J00000000000000000000000',NULL,'ROOT','ÈªòËÆ§ÁªÑÁªá','COMPANY','/01J00000000000000000000003/',1,NULL,0,'ACTIVE',1,'2026-11-05 08:14:06.081',NULL,'2026-11-05 08:14:06.081',NULL);
/*!40000 ALTER TABLE `iam_org_unit` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_password_credential`
--

DROP TABLE IF EXISTS `iam_password_credential`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_password_credential` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `account_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `password_hash` varbinary(255) NOT NULL,
  `hash_algorithm` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `algorithm_params` json NOT NULL,
  `password_changed_at` datetime(3) NOT NULL,
  `expires_at` datetime(3) DEFAULT NULL,
  `must_change` tinyint(1) NOT NULL DEFAULT '0',
  `failed_attempts` int unsigned NOT NULL DEFAULT '0',
  `last_failed_at` datetime(3) DEFAULT NULL,
  `status` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `created_at` datetime(3) NOT NULL,
  `updated_at` datetime(3) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_password_credential_account` (`account_id`),
  CONSTRAINT `fk_password_credential_account` FOREIGN KEY (`account_id`) REFERENCES `iam_account` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_password_credential`
--

LOCK TABLES `iam_password_credential` WRITE;
/*!40000 ALTER TABLE `iam_password_credential` DISABLE KEYS */;
INSERT INTO `iam_password_credential` VALUES ('01M6NCCF26S38SYCARWTTPT27J','01M6NCCF2679YEYAY2XJYE1CCK',_binary 'g\‚´\ı2ädí\ﬁQ\"¥“∏”Ø(\∆\◊X<˝È®ßò*\÷\ﬂI!','argon2id','{\"version\": 19, \"iterations\": 3, \"key_length\": 32, \"memory_kib\": 65536, \"parallelism\": 2, \"salt_base64\": \"CcEFfqaLAiuPiEUc61wh2g\"}','2026-11-05 08:14:40.710',NULL,0,0,NULL,'ACTIVE','2026-11-05 08:14:40.710','2026-11-05 08:21:19.000');
/*!40000 ALTER TABLE `iam_password_credential` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_personnel_approval_exception_outbox`
--

DROP TABLE IF EXISTS `iam_personnel_approval_exception_outbox`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_personnel_approval_exception_outbox` (
  `id` char(26) NOT NULL,
  `tenant_id` char(26) NOT NULL,
  `request_id` char(26) NOT NULL,
  `operator_id` char(26) NOT NULL,
  `submitted_by` char(26) NOT NULL,
  `subject_user_id` char(26) NOT NULL,
  `to_status` varchar(32) NOT NULL,
  `rule_hit` varchar(64) NOT NULL,
  `exception_reason` varchar(500) NOT NULL,
  `approval_reference` varchar(128) NOT NULL DEFAULT '',
  `occurred_at` datetime(3) NOT NULL,
  `status` varchar(16) NOT NULL DEFAULT 'PENDING',
  `attempts` int unsigned NOT NULL DEFAULT '0',
  `next_attempt_at` datetime(3) NOT NULL,
  `last_error` varchar(500) DEFAULT NULL,
  `delivered_at` datetime(3) DEFAULT NULL,
  `created_at` datetime(3) NOT NULL,
  `updated_at` datetime(3) NOT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_personnel_approval_exception_pending` (`status`,`next_attempt_at`),
  KEY `idx_personnel_approval_exception_request` (`tenant_id`,`request_id`),
  KEY `fk_personnel_approval_exception_request` (`request_id`),
  CONSTRAINT `fk_personnel_approval_exception_request` FOREIGN KEY (`request_id`) REFERENCES `iam_personnel_change_request` (`id`) ON DELETE CASCADE,
  CONSTRAINT `chk_personnel_approval_exception_status` CHECK ((`status` in (_utf8mb4'PENDING',_utf8mb4'DELIVERED')))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_personnel_approval_exception_outbox`
--

LOCK TABLES `iam_personnel_approval_exception_outbox` WRITE;
/*!40000 ALTER TABLE `iam_personnel_approval_exception_outbox` DISABLE KEYS */;
/*!40000 ALTER TABLE `iam_personnel_approval_exception_outbox` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_personnel_change_request`
--

DROP TABLE IF EXISTS `iam_personnel_change_request`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_personnel_change_request` (
  `id` char(26) NOT NULL,
  `tenant_id` char(26) NOT NULL,
  `user_id` char(26) NOT NULL,
  `source_membership_id` char(26) DEFAULT NULL,
  `target_org_unit_id` char(26) DEFAULT NULL,
  `target_position_id` char(26) DEFAULT NULL,
  `change_type` varchar(32) NOT NULL,
  `status` varchar(32) NOT NULL,
  `reason` varchar(500) NOT NULL,
  `approval_reference` varchar(128) DEFAULT NULL,
  `handover_reference` varchar(128) DEFAULT NULL,
  `rejection_reason` varchar(500) DEFAULT NULL,
  `effective_at` datetime(3) NOT NULL,
  `submitted_by` char(26) NOT NULL,
  `approved_by` char(26) DEFAULT NULL,
  `approved_at` datetime(3) DEFAULT NULL,
  `executed_at` datetime(3) DEFAULT NULL,
  `cancelled_at` datetime(3) DEFAULT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `updated_at` datetime(3) NOT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_personnel_change_tenant_status_effective` (`tenant_id`,`status`,`effective_at`),
  KEY `idx_personnel_change_user` (`tenant_id`,`user_id`,`created_at`),
  CONSTRAINT `chk_personnel_change_status` CHECK ((`status` in (_utf8mb4'DRAFT',_utf8mb4'PENDING_APPROVAL',_utf8mb4'PENDING_HANDOVER',_utf8mb4'SCHEDULED',_utf8mb4'EXECUTED',_utf8mb4'REJECTED',_utf8mb4'CANCELLED'))),
  CONSTRAINT `chk_personnel_change_type` CHECK ((`change_type` in (_utf8mb4'PROMOTION',_utf8mb4'DEMOTION',_utf8mb4'TRANSFER',_utf8mb4'TERMINATION',_utf8mb4'REHIRE')))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_personnel_change_request`
--

LOCK TABLES `iam_personnel_change_request` WRITE;
/*!40000 ALTER TABLE `iam_personnel_change_request` DISABLE KEYS */;
/*!40000 ALTER TABLE `iam_personnel_change_request` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_personnel_change_transition`
--

DROP TABLE IF EXISTS `iam_personnel_change_transition`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_personnel_change_transition` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `tenant_id` char(26) NOT NULL,
  `request_id` char(26) NOT NULL,
  `from_status` varchar(32) NOT NULL DEFAULT '',
  `to_status` varchar(32) NOT NULL,
  `operator_id` char(26) NOT NULL,
  `reference_value` varchar(500) DEFAULT NULL,
  `created_at` datetime(3) NOT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_personnel_change_transition_request` (`tenant_id`,`request_id`,`id`),
  KEY `fk_personnel_change_transition_request` (`request_id`),
  CONSTRAINT `fk_personnel_change_transition_request` FOREIGN KEY (`request_id`) REFERENCES `iam_personnel_change_request` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_personnel_change_transition`
--

LOCK TABLES `iam_personnel_change_transition` WRITE;
/*!40000 ALTER TABLE `iam_personnel_change_transition` DISABLE KEYS */;
/*!40000 ALTER TABLE `iam_personnel_change_transition` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_personnel_handover_batch`
--

DROP TABLE IF EXISTS `iam_personnel_handover_batch`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_personnel_handover_batch` (
  `id` char(26) NOT NULL,
  `tenant_id` char(26) NOT NULL,
  `request_id` char(26) NOT NULL,
  `user_id` char(26) NOT NULL,
  `status` varchar(24) NOT NULL DEFAULT 'DISCOVERING',
  `cancel_requested_at` datetime(3) DEFAULT NULL,
  `completed_at` datetime(3) DEFAULT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `updated_at` datetime(3) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_personnel_handover_batch_request` (`tenant_id`,`request_id`),
  KEY `idx_personnel_handover_batch_status` (`tenant_id`,`status`,`updated_at`),
  CONSTRAINT `chk_personnel_handover_batch_status` CHECK ((`status` in (_utf8mb4'DISCOVERING',_utf8mb4'FROZEN',_utf8mb4'TRANSFERRING',_utf8mb4'COMPLETED',_utf8mb4'CANCELLED',_utf8mb4'BLOCKED')))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_personnel_handover_batch`
--

LOCK TABLES `iam_personnel_handover_batch` WRITE;
/*!40000 ALTER TABLE `iam_personnel_handover_batch` DISABLE KEYS */;
/*!40000 ALTER TABLE `iam_personnel_handover_batch` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_personnel_handover_item`
--

DROP TABLE IF EXISTS `iam_personnel_handover_item`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_personnel_handover_item` (
  `id` char(26) NOT NULL,
  `tenant_id` char(26) NOT NULL,
  `request_id` char(26) NOT NULL,
  `batch_id` char(26) DEFAULT NULL,
  `system_code` varchar(64) NOT NULL,
  `resource_type` varchar(64) NOT NULL,
  `resource_id` varchar(128) NOT NULL,
  `category` varchar(64) NOT NULL DEFAULT '',
  `resource_name` varchar(255) NOT NULL DEFAULT '',
  `current_owner_id` char(26) NOT NULL,
  `target_owner_id` char(26) DEFAULT NULL,
  `expected_version` bigint unsigned NOT NULL DEFAULT '0',
  `applied_version` bigint unsigned NOT NULL DEFAULT '0',
  `idempotency_key` varchar(160) DEFAULT NULL,
  `lease_id` char(26) DEFAULT NULL,
  `lease_deadline` datetime(3) DEFAULT NULL,
  `attempts` int unsigned NOT NULL DEFAULT '0',
  `next_retry_at` datetime(3) DEFAULT NULL,
  `last_error_code` varchar(64) DEFAULT NULL,
  `evidence_ref` varchar(255) DEFAULT NULL,
  `status` varchar(24) NOT NULL DEFAULT 'PENDING',
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `completed_by` char(26) DEFAULT NULL,
  `completed_at` datetime(3) DEFAULT NULL,
  `created_at` datetime(3) NOT NULL,
  `updated_at` datetime(3) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_personnel_handover_item` (`tenant_id`,`request_id`,`system_code`,`resource_type`,`resource_id`),
  UNIQUE KEY `uq_personnel_handover_item_idempotency` (`idempotency_key`),
  KEY `idx_personnel_handover_owner` (`tenant_id`,`request_id`,`current_owner_id`,`status`),
  KEY `idx_personnel_handover_item_dispatch` (`tenant_id`,`status`,`next_retry_at`,`lease_deadline`),
  KEY `idx_personnel_handover_item_batch` (`batch_id`,`system_code`,`status`),
  CONSTRAINT `chk_personnel_handover_status` CHECK ((`status` in (_utf8mb4'PENDING',_utf8mb4'TRANSFERRED',_utf8mb4'COMPLETED',_utf8mb4'BLOCKED',_utf8mb4'FAILED',_utf8mb4'SKIPPED')))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_personnel_handover_item`
--

LOCK TABLES `iam_personnel_handover_item` WRITE;
/*!40000 ALTER TABLE `iam_personnel_handover_item` DISABLE KEYS */;
/*!40000 ALTER TABLE `iam_personnel_handover_item` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_personnel_handover_receipt`
--

DROP TABLE IF EXISTS `iam_personnel_handover_receipt`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_personnel_handover_receipt` (
  `id` char(26) NOT NULL,
  `tenant_id` char(26) NOT NULL,
  `batch_id` char(26) NOT NULL,
  `item_id` char(26) NOT NULL,
  `system_code` varchar(64) NOT NULL,
  `idempotency_key` varchar(160) NOT NULL,
  `status` varchar(24) NOT NULL,
  `applied_version` bigint unsigned NOT NULL DEFAULT '0',
  `reason_code` varchar(64) DEFAULT NULL,
  `evidence_ref` varchar(255) DEFAULT NULL,
  `received_at` datetime(3) NOT NULL,
  `created_at` datetime(3) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_personnel_handover_receipt_key` (`idempotency_key`),
  KEY `idx_personnel_handover_receipt_item` (`tenant_id`,`item_id`,`received_at`),
  KEY `fk_personnel_handover_receipt_item` (`item_id`),
  CONSTRAINT `fk_personnel_handover_receipt_item` FOREIGN KEY (`item_id`) REFERENCES `iam_personnel_handover_item` (`id`) ON DELETE CASCADE,
  CONSTRAINT `chk_personnel_handover_receipt_status` CHECK ((`status` in (_utf8mb4'APPLIED',_utf8mb4'ALREADY_APPLIED',_utf8mb4'REJECTED',_utf8mb4'RETRYABLE')))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_personnel_handover_receipt`
--

LOCK TABLES `iam_personnel_handover_receipt` WRITE;
/*!40000 ALTER TABLE `iam_personnel_handover_receipt` DISABLE KEYS */;
/*!40000 ALTER TABLE `iam_personnel_handover_receipt` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_personnel_handover_system`
--

DROP TABLE IF EXISTS `iam_personnel_handover_system`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_personnel_handover_system` (
  `batch_id` char(26) NOT NULL,
  `tenant_id` char(26) NOT NULL,
  `system_code` varchar(64) NOT NULL,
  `capability` varchar(24) NOT NULL DEFAULT 'APPLICABLE',
  `frozen` tinyint(1) NOT NULL DEFAULT '0',
  `frozen_at` datetime(3) DEFAULT NULL,
  `discovered_items` int unsigned NOT NULL DEFAULT '0',
  `blocking_reason` varchar(128) DEFAULT NULL,
  `completed_at` datetime(3) DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  PRIMARY KEY (`batch_id`,`system_code`),
  KEY `idx_personnel_handover_system_state` (`tenant_id`,`capability`,`frozen`),
  CONSTRAINT `fk_personnel_handover_system_batch` FOREIGN KEY (`batch_id`) REFERENCES `iam_personnel_handover_batch` (`id`) ON DELETE CASCADE,
  CONSTRAINT `chk_personnel_handover_system_capability` CHECK ((`capability` in (_utf8mb4'APPLICABLE',_utf8mb4'NOT_INSTALLED',_utf8mb4'UNREACHABLE',_utf8mb4'INCOMPATIBLE',_utf8mb4'LICENSE_DENIED')))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_personnel_handover_system`
--

LOCK TABLES `iam_personnel_handover_system` WRITE;
/*!40000 ALTER TABLE `iam_personnel_handover_system` DISABLE KEYS */;
/*!40000 ALTER TABLE `iam_personnel_handover_system` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_position`
--

DROP TABLE IF EXISTS `iam_position`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_position` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `org_unit_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `code` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `name` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL,
  `position_level` varchar(32) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `status` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_position_code` (`tenant_id`,`org_unit_id`,`code`),
  UNIQUE KEY `uq_position_tenant_org_id` (`tenant_id`,`org_unit_id`,`id`),
  UNIQUE KEY `uq_position_tenant_id` (`tenant_id`,`id`),
  KEY `idx_position_org` (`tenant_id`,`org_unit_id`,`status`),
  KEY `fk_position_org` (`org_unit_id`),
  CONSTRAINT `fk_position_org` FOREIGN KEY (`org_unit_id`) REFERENCES `iam_org_unit` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_position_org_tenant` FOREIGN KEY (`tenant_id`, `org_unit_id`) REFERENCES `iam_org_unit` (`tenant_id`, `id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_position_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_position`
--

LOCK TABLES `iam_position` WRITE;
/*!40000 ALTER TABLE `iam_position` DISABLE KEYS */;
INSERT INTO `iam_position` VALUES ('01J00000000000000000000400','01J00000000000000000000000','01J00000000000000000000003','POS-01J00000000000000000000400','Ë∂ÖÁ∫ßÁÆ°ÁêÜÂëò',NULL,'ACTIVE',3,'2026-11-05 08:14:13.112',NULL,'2026-11-05 08:14:16.771',NULL),('01J00000000000000000000401','01J00000000000000000000000','01J00000000000000000000003','POS-01J00000000000000000000401','ÈîÄÂîÆÊÄªÁõë',NULL,'DISABLED',2,'2026-11-05 08:14:13.112',NULL,'2026-11-05 08:14:14.984',NULL),('01J00000000000000000000402','01J00000000000000000000000','01J00000000000000000000003','POS-01J00000000000000000000402','ÊäÄÊúØÊÄªÁõë',NULL,'DISABLED',2,'2026-11-05 08:14:13.112',NULL,'2026-11-05 08:14:14.984',NULL),('01J00000000000000000000403','01J00000000000000000000000','01J00000000000000000000003','POS-01J00000000000000000000403','Ë¥¢Âä°ÊÄªÁõë',NULL,'DISABLED',2,'2026-11-05 08:14:13.112',NULL,'2026-11-05 08:14:14.984',NULL),('01J00000000000000000000404','01J00000000000000000000000','01J00000000000000000000003','POS-01J00000000000000000000404','ÈîÄÂîÆ‰∫∫Âëò',NULL,'DISABLED',2,'2026-11-05 08:14:13.112',NULL,'2026-11-05 08:14:14.984',NULL),('01J00000000000000000000405','01J00000000000000000000000','01J00000000000000000000003','POS-01J00000000000000000000405','ÂÆ°ËÆ°ÁÆ°ÁêÜÂëò',NULL,'DISABLED',2,'2026-11-05 08:14:13.112',NULL,'2026-11-05 08:14:14.984',NULL);
/*!40000 ALTER TABLE `iam_position` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_session`
--

DROP TABLE IF EXISTS `iam_session`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_session` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `account_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `oauth_client_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `refresh_token_hash` binary(32) DEFAULT NULL,
  `token_family_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `device_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `device_name` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `ip_address` varbinary(16) DEFAULT NULL,
  `user_agent` varchar(1000) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` datetime(3) NOT NULL,
  `last_seen_at` datetime(3) NOT NULL,
  `last_interactive_at` datetime(3) NOT NULL,
  `expires_at` datetime(3) NOT NULL,
  `revoked_at` datetime(3) DEFAULT NULL,
  `revoke_reason` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `status` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_session_account` (`tenant_id`,`account_id`,`status`,`expires_at`),
  KEY `idx_session_family` (`token_family_id`),
  KEY `idx_session_expire` (`status`,`expires_at`),
  KEY `fk_session_account` (`account_id`),
  KEY `idx_session_last_interactive` (`tenant_id`,`account_id`,`status`,`last_interactive_at`),
  CONSTRAINT `fk_session_account` FOREIGN KEY (`account_id`) REFERENCES `iam_account` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_session_account_tenant` FOREIGN KEY (`tenant_id`, `account_id`) REFERENCES `iam_account` (`tenant_id`, `id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_session_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_session`
--

LOCK TABLES `iam_session` WRITE;
/*!40000 ALTER TABLE `iam_session` DISABLE KEYS */;
INSERT INTO `iam_session` VALUES ('01M6NCDY78XV3JTTVWF6R6ZPNX','01J00000000000000000000000','01M6NCCF2679YEYAY2XJYE1CCK',NULL,NULL,NULL,NULL,NULL,_binary '¨ˇ','curl/8.7.1','2026-11-05 08:15:29.000','2026-11-05 08:15:29.866','2026-11-05 08:15:29.000','2026-11-05 16:15:29.000','2026-11-05 08:15:43.000','REPLACED_BY_PASSWORD_LOGIN','REVOKED'),('01M6NCEBWRK0TTNCGTASNZ0H1N','01J00000000000000000000000','01M6NCCF2679YEYAY2XJYE1CCK',NULL,NULL,NULL,NULL,NULL,_binary '¨ˇ','curl/8.7.1','2026-11-05 08:15:43.000','2026-11-05 08:21:19.109','2026-11-05 08:15:43.000','2026-11-05 16:15:43.000','2026-11-05 08:21:19.000','REPLACED_BY_PASSWORD_LOGIN','REVOKED'),('01M6NCRM0RG8XM5W05VVJ7MGXN','01J00000000000000000000000','01M6NCCF2679YEYAY2XJYE1CCK',NULL,NULL,NULL,NULL,NULL,_binary '¨ˇ','Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/156.0.0.0 Safari/537.36','2026-11-05 08:21:19.000','2026-11-05 08:21:28.168','2026-11-05 08:21:22.911','2026-11-05 16:21:19.000','2026-11-05 08:21:28.306','GLOBAL_LOGOUT','REVOKED');
/*!40000 ALTER TABLE `iam_session` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_tenant`
--

DROP TABLE IF EXISTS `iam_tenant`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_tenant` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `code` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `name` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL,
  `timezone` varchar(64) COLLATE utf8mb4_unicode_ci NOT NULL,
  `locale` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `status` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_code` (`code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_tenant`
--

LOCK TABLES `iam_tenant` WRITE;
/*!40000 ALTER TABLE `iam_tenant` DISABLE KEYS */;
INSERT INTO `iam_tenant` VALUES ('01J00000000000000000000000','default','ÈªòËÆ§ÁßüÊà∑','Asia/Shanghai','zh-CN','ACTIVE',1,'2026-11-05 08:14:06.045',NULL,'2026-11-05 08:14:06.045',NULL);
/*!40000 ALTER TABLE `iam_tenant` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_tenant_authorization_clone`
--

DROP TABLE IF EXISTS `iam_tenant_authorization_clone`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_tenant_authorization_clone` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `source_tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `target_tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `idempotency_key` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `status` varchar(16) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `created_at` datetime(3) NOT NULL,
  `updated_at` datetime(3) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_tenant_authz_clone_request` (`target_tenant_id`,`idempotency_key`),
  KEY `idx_tenant_authz_clone_target` (`target_tenant_id`,`status`),
  KEY `fk_tenant_authz_clone_source` (`source_tenant_id`),
  CONSTRAINT `fk_tenant_authz_clone_source` FOREIGN KEY (`source_tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_tenant_authz_clone_target` FOREIGN KEY (`target_tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_tenant_authorization_clone`
--

LOCK TABLES `iam_tenant_authorization_clone` WRITE;
/*!40000 ALTER TABLE `iam_tenant_authorization_clone` DISABLE KEYS */;
/*!40000 ALTER TABLE `iam_tenant_authorization_clone` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `iam_user`
--

DROP TABLE IF EXISTS `iam_user`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `iam_user` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `employee_no` varchar(64) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `pms_person_id` varchar(64) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `display_name` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL,
  `legal_name` varchar(128) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `email` varchar(320) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `mobile_ciphertext` varbinary(512) DEFAULT NULL,
  `mobile_hash` binary(32) DEFAULT NULL,
  `avatar_file_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `primary_org_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `manager_user_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `employment_status` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `status` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `valid_until` datetime(3) DEFAULT NULL,
  `expiry_processed_at` datetime(3) DEFAULT NULL,
  `deleted_at` datetime(3) DEFAULT NULL,
  `deleted_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_user_tenant_id` (`tenant_id`,`id`),
  UNIQUE KEY `uk_user_employee_no` (`tenant_id`,`employee_no`),
  UNIQUE KEY `uk_user_pms_person_id` (`tenant_id`,`pms_person_id`),
  KEY `idx_user_tenant_status` (`tenant_id`,`status`),
  KEY `idx_user_manager` (`tenant_id`,`manager_user_id`),
  KEY `idx_user_tenant_deleted` (`tenant_id`,`deleted_at`),
  KEY `idx_user_tenant_primary_org` (`tenant_id`,`primary_org_id`),
  KEY `idx_user_valid_until` (`tenant_id`,`status`,`valid_until`,`expiry_processed_at`),
  CONSTRAINT `fk_user_manager_tenant` FOREIGN KEY (`tenant_id`, `manager_user_id`) REFERENCES `iam_user` (`tenant_id`, `id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_user_primary_org_tenant` FOREIGN KEY (`tenant_id`, `primary_org_id`) REFERENCES `iam_org_unit` (`tenant_id`, `id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_user_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `iam_user`
--

LOCK TABLES `iam_user` WRITE;
/*!40000 ALTER TABLE `iam_user` DISABLE KEYS */;
INSERT INTO `iam_user` VALUES ('01M6NCCF26PJBZBZW1T4V0XAFQ','01J00000000000000000000000',NULL,NULL,'Êú¨Âú∞ÁÆ°ÁêÜÂëò',NULL,NULL,NULL,NULL,NULL,'01J00000000000000000000003',NULL,'ACTIVE','ACTIVE',NULL,NULL,NULL,NULL,1,'2026-11-05 08:14:40.710',NULL,'2026-11-05 08:14:40.710',NULL);
/*!40000 ALTER TABLE `iam_user` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `keycloak_application_client_mapping`
--

DROP TABLE IF EXISTS `keycloak_application_client_mapping`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `keycloak_application_client_mapping` (
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `environment_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `realm` varchar(255) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `keycloak_client_id` varchar(255) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `configuration_hash` char(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT '',
  `status` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `last_synced_at` datetime(3) DEFAULT NULL,
  `created_at` datetime(3) NOT NULL,
  `updated_at` datetime(3) NOT NULL,
  PRIMARY KEY (`tenant_id`,`application_id`,`environment_id`),
  UNIQUE KEY `uk_keycloak_client_mapping_client` (`tenant_id`,`realm`,`keycloak_client_id`),
  KEY `fk_keycloak_client_mapping_environment` (`environment_id`),
  CONSTRAINT `fk_keycloak_client_mapping_application` FOREIGN KEY (`tenant_id`, `application_id`) REFERENCES `platform_application` (`tenant_id`, `id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_keycloak_client_mapping_environment` FOREIGN KEY (`environment_id`) REFERENCES `platform_application_environment` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `chk_keycloak_client_mapping_status` CHECK ((`status` in (_ascii'PENDING',_ascii'SYNCED',_ascii'FAILED')))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `keycloak_application_client_mapping`
--

LOCK TABLES `keycloak_application_client_mapping` WRITE;
/*!40000 ALTER TABLE `keycloak_application_client_mapping` DISABLE KEYS */;
/*!40000 ALTER TABLE `keycloak_application_client_mapping` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `keycloak_authorization_outbox`
--

DROP TABLE IF EXISTS `keycloak_authorization_outbox`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `keycloak_authorization_outbox` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `identity_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `environment_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `event_type` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `authorization_revision` bigint unsigned NOT NULL DEFAULT '0',
  `status` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `available_at` datetime(3) NOT NULL,
  `locked_by` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `locked_at` datetime(3) DEFAULT NULL,
  `attempts` int unsigned NOT NULL DEFAULT '0',
  `last_error_code` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `last_error_message` varchar(1000) DEFAULT NULL,
  `created_at` datetime(3) NOT NULL,
  `completed_at` datetime(3) DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_keycloak_outbox_poll` (`status`,`available_at`,`created_at`),
  KEY `idx_keycloak_outbox_subject` (`tenant_id`,`identity_id`,`application_id`,`status`),
  KEY `fk_keycloak_outbox_application` (`tenant_id`,`application_id`),
  KEY `idx_keycloak_outbox_environment_subject` (`tenant_id`,`identity_id`,`application_id`,`environment_id`,`status`),
  CONSTRAINT `fk_keycloak_outbox_application` FOREIGN KEY (`tenant_id`, `application_id`) REFERENCES `platform_application` (`tenant_id`, `id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_keycloak_outbox_user` FOREIGN KEY (`tenant_id`, `identity_id`) REFERENCES `iam_user` (`tenant_id`, `id`) ON DELETE RESTRICT,
  CONSTRAINT `chk_keycloak_outbox_event` CHECK ((`event_type` in (_ascii'AUTHORIZATION_CHANGED',_ascii'ORGANIZATION_CHANGED',_ascii'IDENTITY_CHANGED',_ascii'FULL_RECONCILE'))),
  CONSTRAINT `chk_keycloak_outbox_status` CHECK ((`status` in (_ascii'PENDING',_ascii'RUNNING',_ascii'SUCCEEDED',_ascii'FAILED')))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `keycloak_authorization_outbox`
--

LOCK TABLES `keycloak_authorization_outbox` WRITE;
/*!40000 ALTER TABLE `keycloak_authorization_outbox` DISABLE KEYS */;
/*!40000 ALTER TABLE `keycloak_authorization_outbox` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `keycloak_authorization_outbox_expansion`
--

DROP TABLE IF EXISTS `keycloak_authorization_outbox_expansion`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `keycloak_authorization_outbox_expansion` (
  `source_outbox_event_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `environment_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `outbox_event_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `created_at` datetime(3) NOT NULL,
  PRIMARY KEY (`source_outbox_event_id`,`environment_id`),
  UNIQUE KEY `uk_keycloak_outbox_expansion_event` (`outbox_event_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `keycloak_authorization_outbox_expansion`
--

LOCK TABLES `keycloak_authorization_outbox_expansion` WRITE;
/*!40000 ALTER TABLE `keycloak_authorization_outbox_expansion` DISABLE KEYS */;
/*!40000 ALTER TABLE `keycloak_authorization_outbox_expansion` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `keycloak_authorization_projection`
--

DROP TABLE IF EXISTS `keycloak_authorization_projection`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `keycloak_authorization_projection` (
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `identity_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `environment_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_code` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `keycloak_client_id` varchar(255) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `authorization_revision` bigint unsigned NOT NULL DEFAULT '0',
  `role_config_hash` varchar(128) NOT NULL DEFAULT '',
  `user_enabled` tinyint(1) NOT NULL DEFAULT '1',
  `status` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `last_synced_at` datetime(3) DEFAULT NULL,
  `last_error_code` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `last_error_message` varchar(1000) DEFAULT NULL,
  `created_at` datetime(3) NOT NULL,
  `updated_at` datetime(3) NOT NULL,
  PRIMARY KEY (`tenant_id`,`identity_id`,`application_id`,`environment_id`),
  KEY `idx_keycloak_projection_application_status` (`tenant_id`,`application_id`,`status`,`updated_at`),
  KEY `idx_keycloak_projection_environment_status` (`tenant_id`,`application_id`,`environment_id`,`status`,`updated_at`),
  KEY `idx_keycloak_projection_eligibility` (`status`,`user_enabled`,`updated_at`),
  CONSTRAINT `fk_keycloak_projection_application` FOREIGN KEY (`tenant_id`, `application_id`) REFERENCES `platform_application` (`tenant_id`, `id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_keycloak_projection_user` FOREIGN KEY (`tenant_id`, `identity_id`) REFERENCES `iam_user` (`tenant_id`, `id`) ON DELETE RESTRICT,
  CONSTRAINT `chk_keycloak_projection_status` CHECK ((`status` in (_ascii'PENDING',_ascii'SYNCING',_ascii'SYNCED',_ascii'FAILED')))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `keycloak_authorization_projection`
--

LOCK TABLES `keycloak_authorization_projection` WRITE;
/*!40000 ALTER TABLE `keycloak_authorization_projection` DISABLE KEYS */;
/*!40000 ALTER TABLE `keycloak_authorization_projection` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `keycloak_authorization_reconcile_backfill`
--

DROP TABLE IF EXISTS `keycloak_authorization_reconcile_backfill`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `keycloak_authorization_reconcile_backfill` (
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `identity_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `environment_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `outbox_event_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `created_at` datetime(3) NOT NULL,
  PRIMARY KEY (`tenant_id`,`identity_id`,`application_id`,`environment_id`),
  UNIQUE KEY `uk_keycloak_reconcile_backfill_event` (`outbox_event_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `keycloak_authorization_reconcile_backfill`
--

LOCK TABLES `keycloak_authorization_reconcile_backfill` WRITE;
/*!40000 ALTER TABLE `keycloak_authorization_reconcile_backfill` DISABLE KEYS */;
/*!40000 ALTER TABLE `keycloak_authorization_reconcile_backfill` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `keycloak_broker_login_verification`
--

DROP TABLE IF EXISTS `keycloak_broker_login_verification`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `keycloak_broker_login_verification` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `environment_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `identity_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `issuer` varchar(1024) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `keycloak_client_id` varchar(255) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `configuration_hash` char(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT '',
  `verified_by_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `session_id` varchar(255) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `verified_at` datetime(3) NOT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_keycloak_broker_verification_scope` (`tenant_id`,`application_id`,`environment_id`,`verified_at`),
  KEY `fk_keycloak_broker_verification_user` (`tenant_id`,`identity_id`),
  KEY `fk_keycloak_broker_verification_environment` (`environment_id`),
  CONSTRAINT `fk_keycloak_broker_verification_application` FOREIGN KEY (`tenant_id`, `application_id`) REFERENCES `platform_application` (`tenant_id`, `id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_keycloak_broker_verification_environment` FOREIGN KEY (`environment_id`) REFERENCES `platform_application_environment` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_keycloak_broker_verification_user` FOREIGN KEY (`tenant_id`, `identity_id`) REFERENCES `iam_user` (`tenant_id`, `id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `keycloak_broker_login_verification`
--

LOCK TABLES `keycloak_broker_login_verification` WRITE;
/*!40000 ALTER TABLE `keycloak_broker_login_verification` DISABLE KEYS */;
/*!40000 ALTER TABLE `keycloak_broker_login_verification` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `keycloak_cutover_lifecycle`
--

DROP TABLE IF EXISTS `keycloak_cutover_lifecycle`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `keycloak_cutover_lifecycle` (
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `environment_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `status` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `observation_started_at` datetime(3) DEFAULT NULL,
  `observation_ends_at` datetime(3) DEFAULT NULL,
  `switched_at` datetime(3) DEFAULT NULL,
  `rollback_deadline_at` datetime(3) DEFAULT NULL,
  `rolled_back_at` datetime(3) DEFAULT NULL,
  `created_at` datetime(3) NOT NULL,
  `updated_at` datetime(3) NOT NULL,
  PRIMARY KEY (`tenant_id`,`application_id`,`environment_id`),
  KEY `fk_keycloak_cutover_lifecycle_environment` (`environment_id`),
  CONSTRAINT `fk_keycloak_cutover_lifecycle_application` FOREIGN KEY (`tenant_id`, `application_id`) REFERENCES `platform_application` (`tenant_id`, `id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_keycloak_cutover_lifecycle_environment` FOREIGN KEY (`environment_id`) REFERENCES `platform_application_environment` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `chk_keycloak_cutover_lifecycle_status` CHECK ((`status` in (_utf8mb4'NOT_STARTED',_utf8mb4'OBSERVING',_utf8mb4'READY_TO_SWITCH',_utf8mb4'SWITCHED',_utf8mb4'ROLLED_BACK',_utf8mb4'FAILED')))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `keycloak_cutover_lifecycle`
--

LOCK TABLES `keycloak_cutover_lifecycle` WRITE;
/*!40000 ALTER TABLE `keycloak_cutover_lifecycle` DISABLE KEYS */;
/*!40000 ALTER TABLE `keycloak_cutover_lifecycle` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `keycloak_cutover_timeline_event`
--

DROP TABLE IF EXISTS `keycloak_cutover_timeline_event`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `keycloak_cutover_timeline_event` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `environment_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `event_type` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `actor_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `summary` varchar(1024) NOT NULL,
  `occurred_at` datetime(3) NOT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_keycloak_cutover_timeline_scope` (`tenant_id`,`application_id`,`environment_id`,`occurred_at`),
  KEY `fk_keycloak_cutover_timeline_environment` (`environment_id`),
  CONSTRAINT `fk_keycloak_cutover_timeline_application` FOREIGN KEY (`tenant_id`, `application_id`) REFERENCES `platform_application` (`tenant_id`, `id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_keycloak_cutover_timeline_environment` FOREIGN KEY (`environment_id`) REFERENCES `platform_application_environment` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `keycloak_cutover_timeline_event`
--

LOCK TABLES `keycloak_cutover_timeline_event` WRITE;
/*!40000 ALTER TABLE `keycloak_cutover_timeline_event` DISABLE KEYS */;
/*!40000 ALTER TABLE `keycloak_cutover_timeline_event` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `keycloak_event_cursor`
--

DROP TABLE IF EXISTS `keycloak_event_cursor`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `keycloak_event_cursor` (
  `realm` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `last_event_time` datetime(3) NOT NULL,
  `last_event_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `consecutive_failures` int unsigned NOT NULL DEFAULT '0',
  `last_error` varchar(500) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  PRIMARY KEY (`realm`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `keycloak_event_cursor`
--

LOCK TABLES `keycloak_event_cursor` WRITE;
/*!40000 ALTER TABLE `keycloak_event_cursor` DISABLE KEYS */;
INSERT INTO `keycloak_event_cursor` VALUES ('basic-platform','2026-11-05 08:22:24.108',NULL,0,NULL,'2026-11-05 08:22:24.157');
/*!40000 ALTER TABLE `keycloak_event_cursor` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `keycloak_switch_readiness`
--

DROP TABLE IF EXISTS `keycloak_switch_readiness`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `keycloak_switch_readiness` (
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `environment_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `client_ready` tinyint(1) NOT NULL DEFAULT '0',
  `role_catalog_synced` tinyint(1) NOT NULL DEFAULT '0',
  `user_projection_completed` tinyint(1) NOT NULL DEFAULT '0',
  `broker_login_verified` tinyint(1) NOT NULL DEFAULT '0',
  `client_configuration_hash` char(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT '',
  `broker_verified_configuration_hash` char(64) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `broker_verified_identity_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `broker_verified_issuer` varchar(1024) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `broker_verified_client_id` varchar(255) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `broker_verified_by_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `broker_verified_session_id` varchar(255) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `broker_verified_at` datetime(3) DEFAULT NULL,
  `created_at` datetime(3) NOT NULL,
  `updated_at` datetime(3) NOT NULL,
  PRIMARY KEY (`tenant_id`,`application_id`,`environment_id`),
  KEY `fk_keycloak_switch_readiness_environment` (`environment_id`),
  CONSTRAINT `fk_keycloak_switch_readiness_application` FOREIGN KEY (`tenant_id`, `application_id`) REFERENCES `platform_application` (`tenant_id`, `id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_keycloak_switch_readiness_environment` FOREIGN KEY (`environment_id`) REFERENCES `platform_application_environment` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `keycloak_switch_readiness`
--

LOCK TABLES `keycloak_switch_readiness` WRITE;
/*!40000 ALTER TABLE `keycloak_switch_readiness` DISABLE KEYS */;
/*!40000 ALTER TABLE `keycloak_switch_readiness` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `license_artifact`
--

DROP TABLE IF EXISTS `license_artifact`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `license_artifact` (
  `digest` varchar(64) NOT NULL,
  `raw_jws` mediumtext NOT NULL,
  `version` bigint unsigned NOT NULL,
  `created_at` datetime(3) NOT NULL,
  PRIMARY KEY (`digest`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `license_artifact`
--

LOCK TABLES `license_artifact` WRITE;
/*!40000 ALTER TABLE `license_artifact` DISABLE KEYS */;
/*!40000 ALTER TABLE `license_artifact` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `license_clock_recovery`
--

DROP TABLE IF EXISTS `license_clock_recovery`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `license_clock_recovery` (
  `id` varchar(128) NOT NULL,
  `license_digest` varchar(64) NOT NULL,
  `anchor_at` bigint NOT NULL,
  `raw_jws` mediumtext NOT NULL,
  `created_at` datetime(3) NOT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `license_clock_recovery`
--

LOCK TABLES `license_clock_recovery` WRITE;
/*!40000 ALTER TABLE `license_clock_recovery` DISABLE KEYS */;
/*!40000 ALTER TABLE `license_clock_recovery` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `license_deployment`
--

DROP TABLE IF EXISTS `license_deployment`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `license_deployment` (
  `id` bigint unsigned NOT NULL,
  `instance_id` varchar(128) NOT NULL,
  `customer_id` varchar(128) NOT NULL,
  `environment` varchar(128) NOT NULL,
  `revision` bigint unsigned NOT NULL DEFAULT '0',
  `current_digest` varchar(64) NOT NULL DEFAULT '',
  `pending_digest` varchar(64) NOT NULL DEFAULT '',
  `highest_version` bigint unsigned NOT NULL DEFAULT '0',
  `highest_observed_at` bigint NOT NULL DEFAULT '0',
  `clock_blocked` tinyint(1) NOT NULL DEFAULT '0',
  `created_at` datetime(3) NOT NULL,
  `updated_at` datetime(3) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_license_instance` (`instance_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `license_deployment`
--

LOCK TABLES `license_deployment` WRITE;
/*!40000 ALTER TABLE `license_deployment` DISABLE KEYS */;
/*!40000 ALTER TABLE `license_deployment` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `license_event`
--

DROP TABLE IF EXISTS `license_event`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `license_event` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `kind` varchar(64) NOT NULL,
  `digest` varchar(64) NOT NULL DEFAULT '',
  `version` bigint unsigned NOT NULL DEFAULT '0',
  `revision` bigint unsigned NOT NULL DEFAULT '0',
  `tenant_id` varchar(26) NOT NULL DEFAULT '',
  `user_id` varchar(26) NOT NULL DEFAULT '',
  `created_at` datetime(3) NOT NULL,
  PRIMARY KEY (`id`),
  KEY `ix_license_event_time` (`created_at`,`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `license_event`
--

LOCK TABLES `license_event` WRITE;
/*!40000 ALTER TABLE `license_event` DISABLE KEYS */;
/*!40000 ALTER TABLE `license_event` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `license_installation_baseline`
--

DROP TABLE IF EXISTS `license_installation_baseline`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `license_installation_baseline` (
  `id` bigint unsigned NOT NULL,
  `scenario` varchar(32) NOT NULL,
  `project` varchar(128) NOT NULL,
  `instance_id` varchar(128) NOT NULL,
  `environment` varchar(128) NOT NULL,
  `evidence_digest` varchar(64) NOT NULL,
  `evidence_json` mediumtext NOT NULL,
  `collected_at` datetime(3) NOT NULL,
  `created_at` datetime(3) NOT NULL,
  `tenant_id` varchar(128) NOT NULL,
  `user_id` varchar(128) NOT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `license_installation_baseline`
--

LOCK TABLES `license_installation_baseline` WRITE;
/*!40000 ALTER TABLE `license_installation_baseline` DISABLE KEYS */;
/*!40000 ALTER TABLE `license_installation_baseline` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `license_runtime_application`
--

DROP TABLE IF EXISTS `license_runtime_application`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `license_runtime_application` (
  `application` varchar(128) NOT NULL,
  `state` varchar(32) NOT NULL,
  `registration_mode` varchar(32) NOT NULL DEFAULT 'LEGACY_IMAGE_V1',
  `catalog_version` int unsigned NOT NULL DEFAULT '0',
  `revision` bigint unsigned NOT NULL,
  `migration_eligible` tinyint(1) NOT NULL DEFAULT '0',
  `content_digest` varchar(64) NOT NULL DEFAULT '',
  `updated_at` datetime(3) NOT NULL,
  PRIMARY KEY (`application`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `license_runtime_application`
--

LOCK TABLES `license_runtime_application` WRITE;
/*!40000 ALTER TABLE `license_runtime_application` DISABLE KEYS */;
/*!40000 ALTER TABLE `license_runtime_application` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `license_runtime_inventory`
--

DROP TABLE IF EXISTS `license_runtime_inventory`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `license_runtime_inventory` (
  `id` bigint unsigned NOT NULL,
  `project` varchar(128) NOT NULL,
  `evidence_digest` varchar(64) NOT NULL,
  `collected_at` datetime(3) NOT NULL,
  `created_at` datetime(3) NOT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `license_runtime_inventory`
--

LOCK TABLES `license_runtime_inventory` WRITE;
/*!40000 ALTER TABLE `license_runtime_inventory` DISABLE KEYS */;
/*!40000 ALTER TABLE `license_runtime_inventory` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `license_runtime_lifecycle_event`
--

DROP TABLE IF EXISTS `license_runtime_lifecycle_event`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `license_runtime_lifecycle_event` (
  `operation_id` varchar(128) NOT NULL,
  `application` varchar(128) NOT NULL,
  `request_digest` varchar(64) NOT NULL,
  `release_digest` varchar(71) NOT NULL,
  `old_specs` mediumtext NOT NULL,
  `new_specs` mediumtext NOT NULL,
  `revision` bigint unsigned NOT NULL,
  `tenant_id` varchar(128) NOT NULL,
  `user_id` varchar(128) NOT NULL,
  `created_at` datetime(3) NOT NULL,
  PRIMARY KEY (`operation_id`),
  KEY `ix_license_runtime_lifecycle_application` (`application`,`revision`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `license_runtime_lifecycle_event`
--

LOCK TABLES `license_runtime_lifecycle_event` WRITE;
/*!40000 ALTER TABLE `license_runtime_lifecycle_event` DISABLE KEYS */;
/*!40000 ALTER TABLE `license_runtime_lifecycle_event` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `license_runtime_member`
--

DROP TABLE IF EXISTS `license_runtime_member`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `license_runtime_member` (
  `service_id` varchar(128) NOT NULL,
  `application` varchar(128) NOT NULL,
  `environment` varchar(128) NOT NULL,
  `oauth_client_id` varchar(128) NOT NULL,
  `registration_protocol` int unsigned NOT NULL DEFAULT '1',
  `catalog_version` int unsigned NOT NULL DEFAULT '0',
  `credential_generation` varchar(128) NOT NULL DEFAULT '',
  `coverage_digest` varchar(71) NOT NULL,
  `image_digest` varchar(71) NOT NULL,
  `ready_at` datetime(3) DEFAULT NULL,
  `issued_revision` bigint unsigned NOT NULL DEFAULT '0',
  `issued_digest` varchar(64) NOT NULL DEFAULT '',
  `raw_jws` mediumtext NOT NULL,
  `ack_revision` bigint unsigned NOT NULL DEFAULT '0',
  `ack_at` datetime(3) DEFAULT NULL,
  `created_at` datetime(3) NOT NULL,
  `retired_at` datetime(3) DEFAULT NULL,
  PRIMARY KEY (`service_id`),
  UNIQUE KEY `uq_license_runtime_client` (`oauth_client_id`),
  KEY `ix_license_runtime_application` (`application`,`service_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `license_runtime_member`
--

LOCK TABLES `license_runtime_member` WRITE;
/*!40000 ALTER TABLE `license_runtime_member` DISABLE KEYS */;
/*!40000 ALTER TABLE `license_runtime_member` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `license_runtime_retired_client`
--

DROP TABLE IF EXISTS `license_runtime_retired_client`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `license_runtime_retired_client` (
  `oauth_client_id` varchar(128) NOT NULL,
  `service_id` varchar(128) NOT NULL,
  `retired_at` datetime(3) NOT NULL,
  PRIMARY KEY (`oauth_client_id`),
  KEY `ix_license_runtime_retired_service` (`service_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `license_runtime_retired_client`
--

LOCK TABLES `license_runtime_retired_client` WRITE;
/*!40000 ALTER TABLE `license_runtime_retired_client` DISABLE KEYS */;
/*!40000 ALTER TABLE `license_runtime_retired_client` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `notification_delivery`
--

DROP TABLE IF EXISTS `notification_delivery`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `notification_delivery` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `message_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `recipient_user_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `status` varchar(16) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `attempt_count` int unsigned NOT NULL DEFAULT '0',
  `last_error` varchar(500) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '',
  `next_retry_at` datetime(3) DEFAULT NULL,
  `locked_until` datetime(3) DEFAULT NULL,
  `delivered_at` datetime(3) DEFAULT NULL,
  `read_at` datetime(3) DEFAULT NULL,
  `created_at` datetime(3) NOT NULL,
  `updated_at` datetime(3) NOT NULL,
  `remind_at` datetime(3) DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_notification_delivery_recipient` (`message_id`,`recipient_user_id`),
  KEY `idx_notification_delivery_inbox` (`tenant_id`,`recipient_user_id`,`status`,`delivered_at`),
  KEY `idx_notification_delivery_retry` (`status`,`next_retry_at`,`locked_until`),
  KEY `fk_notification_delivery_recipient` (`recipient_user_id`),
  KEY `idx_notification_delivery_remind` (`tenant_id`,`recipient_user_id`,`remind_at`),
  CONSTRAINT `fk_notification_delivery_message` FOREIGN KEY (`message_id`) REFERENCES `notification_message` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_notification_delivery_recipient` FOREIGN KEY (`recipient_user_id`) REFERENCES `iam_user` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_notification_delivery_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `notification_delivery`
--

LOCK TABLES `notification_delivery` WRITE;
/*!40000 ALTER TABLE `notification_delivery` DISABLE KEYS */;
/*!40000 ALTER TABLE `notification_delivery` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `notification_event_inbox`
--

DROP TABLE IF EXISTS `notification_event_inbox`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `notification_event_inbox` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `source_application` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `source_environment` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `source_event_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `payload` json NOT NULL,
  `status` varchar(16) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `attempt_count` int unsigned NOT NULL DEFAULT '0',
  `next_retry_at` datetime(3) DEFAULT NULL,
  `locked_until` datetime(3) DEFAULT NULL,
  `last_error_code` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT '',
  `last_error_message` varchar(500) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '',
  `message_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `received_at` datetime(3) NOT NULL,
  `processed_at` datetime(3) DEFAULT NULL,
  `created_at` datetime(3) NOT NULL,
  `updated_at` datetime(3) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_notification_event_inbox_source` (`tenant_id`,`source_application`,`source_environment`,`source_event_id`),
  KEY `idx_notification_event_inbox_claim` (`status`,`next_retry_at`,`locked_until`,`received_at`),
  KEY `idx_notification_event_inbox_tenant` (`tenant_id`,`received_at`),
  CONSTRAINT `fk_notification_event_inbox_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `notification_event_inbox`
--

LOCK TABLES `notification_event_inbox` WRITE;
/*!40000 ALTER TABLE `notification_event_inbox` DISABLE KEYS */;
/*!40000 ALTER TABLE `notification_event_inbox` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `notification_message`
--

DROP TABLE IF EXISTS `notification_message`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `notification_message` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `source_application` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT '',
  `source_environment` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT '',
  `source_event_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT '',
  `event_type` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT '',
  `notification_scope` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT 'PLATFORM',
  `priority` varchar(16) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT 'NORMAL',
  `template_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `template_version_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `category` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `title` varchar(500) COLLATE utf8mb4_unicode_ci NOT NULL,
  `content` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `target_url` varchar(1000) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '',
  `reference_type` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT '',
  `reference_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT '',
  `idempotency_key` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `occurred_at` datetime(3) DEFAULT NULL,
  `expires_at` datetime(3) DEFAULT NULL,
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_notification_message_idempotency` (`tenant_id`,`idempotency_key`),
  KEY `idx_notification_message_template` (`tenant_id`,`template_id`,`created_at`),
  KEY `fk_notification_message_template` (`template_id`),
  KEY `fk_notification_message_template_version` (`template_version_id`),
  KEY `idx_notification_message_source_event` (`tenant_id`,`source_application`,`source_environment`,`source_event_id`),
  CONSTRAINT `fk_notification_message_template` FOREIGN KEY (`template_id`) REFERENCES `notification_template` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_notification_message_template_version` FOREIGN KEY (`template_version_id`) REFERENCES `notification_template_version` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_notification_message_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `notification_message`
--

LOCK TABLES `notification_message` WRITE;
/*!40000 ALTER TABLE `notification_message` DISABLE KEYS */;
/*!40000 ALTER TABLE `notification_message` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `notification_setting`
--

DROP TABLE IF EXISTS `notification_setting`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `notification_setting` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `inbox_enabled` tinyint(1) NOT NULL DEFAULT '1',
  `email_enabled` tinyint(1) NOT NULL DEFAULT '1',
  `reminder_frequency` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT 'DAILY',
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_notification_setting_tenant` (`tenant_id`),
  CONSTRAINT `fk_notification_setting_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `notification_setting`
--

LOCK TABLES `notification_setting` WRITE;
/*!40000 ALTER TABLE `notification_setting` DISABLE KEYS */;
/*!40000 ALTER TABLE `notification_setting` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `notification_template`
--

DROP TABLE IF EXISTS `notification_template`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `notification_template` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `code` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `name` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL,
  `status` varchar(16) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `current_version` bigint unsigned NOT NULL DEFAULT '1',
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_notification_template_code` (`tenant_id`,`code`),
  KEY `idx_notification_template_status` (`tenant_id`,`status`,`updated_at`),
  CONSTRAINT `fk_notification_template_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `notification_template`
--

LOCK TABLES `notification_template` WRITE;
/*!40000 ALTER TABLE `notification_template` DISABLE KEYS */;
INSERT INTO `notification_template` VALUES ('01J00000000000000000000501','01J00000000000000000000000','subsystem.lifecycle.succeeded','Â≠êÁ≥ªÁªüÊé•ÂÖ•ÊàêÂäü','ACTIVE',1,1,'2026-11-05 08:14:15.301',NULL,'2026-11-05 08:14:15.301',NULL),('01J00000000000000000000502','01J00000000000000000000000','subsystem.lifecycle.failed','Â≠êÁ≥ªÁªüÊé•ÂÖ•Â§±Ë¥•','ACTIVE',1,1,'2026-11-05 08:14:15.301',NULL,'2026-11-05 08:14:15.301',NULL),('01J00000000000000000000521','01J00000000000000000000000','personnel_change_executed','‰∫∫ÂëòÂºÇÂä®Â∑≤ÁîüÊïà','ACTIVE',1,1,'2026-11-05 08:14:15.661',NULL,'2026-11-05 08:14:15.661',NULL);
/*!40000 ALTER TABLE `notification_template` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `notification_template_version`
--

DROP TABLE IF EXISTS `notification_template_version`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `notification_template_version` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `template_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `version` bigint unsigned NOT NULL,
  `status` varchar(16) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `title_template` varchar(500) COLLATE utf8mb4_unicode_ci NOT NULL,
  `body_template` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `variables_json` json NOT NULL,
  `published_at` datetime(3) NOT NULL,
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_notification_template_version` (`template_id`,`version`),
  KEY `idx_notification_template_version_current` (`tenant_id`,`template_id`,`version`),
  CONSTRAINT `fk_notification_template_version_template` FOREIGN KEY (`template_id`) REFERENCES `notification_template` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_notification_template_version_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `notification_template_version`
--

LOCK TABLES `notification_template_version` WRITE;
/*!40000 ALTER TABLE `notification_template_version` DISABLE KEYS */;
INSERT INTO `notification_template_version` VALUES ('01J00000000000000000000511','01J00000000000000000000501','01J00000000000000000000000',1,'PUBLISHED','Â≠êÁ≥ªÁªüÊé•ÂÖ•ÊàêÂäü','{{application_name}}Ôºà{{application_code}}/{{environment}}ÔºâÊé•ÂÖ•ÊàêÂäüÔºåÂèØ‰ª•ÂºÄÂßã‰ΩøÁî®„ÄÇ','[{\"name\": \"application_name\", \"required\": true, \"max_length\": 128}, {\"name\": \"application_code\", \"required\": true, \"max_length\": 64}, {\"name\": \"environment\", \"required\": true, \"max_length\": 16}]','2026-11-05 08:14:15.305','2026-11-05 08:14:15.305',NULL),('01J00000000000000000000512','01J00000000000000000000502','01J00000000000000000000000',1,'PUBLISHED','Â≠êÁ≥ªÁªüÊé•ÂÖ•Â§±Ë¥•','{{application_name}}Ôºà{{application_code}}/{{environment}}ÔºâÊé•ÂÖ•Â§±Ë¥•Ôºö{{detail}}','[{\"name\": \"application_name\", \"required\": true, \"max_length\": 128}, {\"name\": \"application_code\", \"required\": true, \"max_length\": 64}, {\"name\": \"environment\", \"required\": true, \"max_length\": 16}, {\"name\": \"detail\", \"required\": false, \"max_length\": 500}]','2026-11-05 08:14:15.305','2026-11-05 08:14:15.305',NULL),('01J00000000000000000000522','01J00000000000000000000521','01J00000000000000000000000',1,'PUBLISHED','‰∫∫ÂëòÂºÇÂä®Â∑≤ÁîüÊïà','‰∫∫ÂëòÂºÇÂä®Âçï {{request_id}} Â∑≤ÁîüÊïàÔºåÁ±ªÂûãÔºö{{change_type}}„ÄÇÂéüÂõ†Ôºö{{reason}}','[{\"name\": \"request_id\", \"required\": true, \"max_length\": 64}, {\"name\": \"change_type\", \"required\": true, \"max_length\": 32}, {\"name\": \"reason\", \"required\": true, \"max_length\": 500}]','2026-11-05 08:14:15.663','2026-11-05 08:14:15.663',NULL);
/*!40000 ALTER TABLE `notification_template_version` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `notification_user_stat`
--

DROP TABLE IF EXISTS `notification_user_stat`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `notification_user_stat` (
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `user_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `unread_count` bigint unsigned NOT NULL DEFAULT '0',
  `updated_at` datetime(3) NOT NULL,
  PRIMARY KEY (`tenant_id`,`user_id`),
  KEY `fk_notification_user_stat_user` (`user_id`),
  CONSTRAINT `fk_notification_user_stat_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_notification_user_stat_user` FOREIGN KEY (`user_id`) REFERENCES `iam_user` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `notification_user_stat`
--

LOCK TABLES `notification_user_stat` WRITE;
/*!40000 ALTER TABLE `notification_user_stat` DISABLE KEYS */;
/*!40000 ALTER TABLE `notification_user_stat` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `oauth_authorization_code`
--

DROP TABLE IF EXISTS `oauth_authorization_code`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `oauth_authorization_code` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `oauth_client_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `session_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `account_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `user_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `code_hash` binary(32) NOT NULL,
  `redirect_uri` varchar(2048) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `scope` varchar(2048) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `nonce` varchar(255) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `code_challenge` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `code_challenge_method` varchar(16) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `created_at` datetime(3) NOT NULL,
  `expires_at` datetime(3) NOT NULL,
  `consumed_at` datetime(3) DEFAULT NULL,
  `status` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_oauth_authorization_code_hash` (`code_hash`),
  KEY `idx_oauth_authorization_code_client` (`tenant_id`,`oauth_client_id`,`status`,`expires_at`),
  KEY `idx_oauth_authorization_code_session` (`tenant_id`,`session_id`,`status`,`expires_at`),
  KEY `idx_oauth_authorization_code_user` (`tenant_id`,`user_id`,`status`,`expires_at`),
  KEY `fk_oauth_authorization_code_client` (`oauth_client_id`),
  KEY `fk_oauth_authorization_code_session` (`session_id`),
  KEY `fk_oauth_authorization_code_account` (`account_id`),
  KEY `fk_oauth_authorization_code_user` (`user_id`),
  CONSTRAINT `fk_oauth_authorization_code_account` FOREIGN KEY (`account_id`) REFERENCES `iam_account` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_oauth_authorization_code_client` FOREIGN KEY (`oauth_client_id`) REFERENCES `platform_oauth_client` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_oauth_authorization_code_session` FOREIGN KEY (`session_id`) REFERENCES `iam_session` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_oauth_authorization_code_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_oauth_authorization_code_user` FOREIGN KEY (`user_id`) REFERENCES `iam_user` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `oauth_authorization_code`
--

LOCK TABLES `oauth_authorization_code` WRITE;
/*!40000 ALTER TABLE `oauth_authorization_code` DISABLE KEYS */;
/*!40000 ALTER TABLE `oauth_authorization_code` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `oauth_client_assertion_replay`
--

DROP TABLE IF EXISTS `oauth_client_assertion_replay`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `oauth_client_assertion_replay` (
  `oauth_client_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `jti_hash` binary(32) NOT NULL,
  `expires_at` datetime(3) NOT NULL,
  `created_at` datetime(3) NOT NULL,
  PRIMARY KEY (`oauth_client_id`,`jti_hash`),
  KEY `idx_oauth_client_assertion_replay_expiry` (`expires_at`),
  CONSTRAINT `fk_oauth_client_assertion_replay_client` FOREIGN KEY (`oauth_client_id`) REFERENCES `platform_oauth_client` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `oauth_client_assertion_replay`
--

LOCK TABLES `oauth_client_assertion_replay` WRITE;
/*!40000 ALTER TABLE `oauth_client_assertion_replay` DISABLE KEYS */;
/*!40000 ALTER TABLE `oauth_client_assertion_replay` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `oauth_client_jwk`
--

DROP TABLE IF EXISTS `oauth_client_jwk`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `oauth_client_jwk` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `oauth_client_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `key_id` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL,
  `public_jwk` json NOT NULL,
  `algorithm` varchar(16) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `valid_from` datetime(3) NOT NULL,
  `valid_until` datetime(3) DEFAULT NULL,
  `revoked_at` datetime(3) DEFAULT NULL,
  `status` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `created_at` datetime(3) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_oauth_client_jwk_kid` (`oauth_client_id`,`key_id`),
  KEY `idx_oauth_client_jwk_active` (`oauth_client_id`,`status`,`valid_until`),
  CONSTRAINT `fk_oauth_client_jwk_client` FOREIGN KEY (`oauth_client_id`) REFERENCES `platform_oauth_client` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `oauth_client_jwk`
--

LOCK TABLES `oauth_client_jwk` WRITE;
/*!40000 ALTER TABLE `oauth_client_jwk` DISABLE KEYS */;
/*!40000 ALTER TABLE `oauth_client_jwk` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `oauth_pushed_authorization_request`
--

DROP TABLE IF EXISTS `oauth_pushed_authorization_request`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `oauth_pushed_authorization_request` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `oauth_client_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `request_uri_hash` binary(32) NOT NULL,
  `redirect_uri` varchar(2048) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL,
  `scope` varchar(2048) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `state` varchar(1024) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL,
  `nonce` varchar(512) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL,
  `code_challenge` varchar(256) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `code_challenge_method` varchar(16) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `request_object_hash` binary(32) DEFAULT NULL,
  `created_at` datetime(3) NOT NULL,
  `expires_at` datetime(3) NOT NULL,
  `consumed_at` datetime(3) DEFAULT NULL,
  `status` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_oauth_par_request_uri_hash` (`request_uri_hash`),
  KEY `idx_oauth_par_client` (`tenant_id`,`oauth_client_id`,`status`,`expires_at`),
  KEY `fk_oauth_par_client` (`oauth_client_id`),
  CONSTRAINT `fk_oauth_par_client` FOREIGN KEY (`oauth_client_id`) REFERENCES `platform_oauth_client` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_oauth_par_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `oauth_pushed_authorization_request`
--

LOCK TABLES `oauth_pushed_authorization_request` WRITE;
/*!40000 ALTER TABLE `oauth_pushed_authorization_request` DISABLE KEYS */;
/*!40000 ALTER TABLE `oauth_pushed_authorization_request` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `oauth_refresh_token`
--

DROP TABLE IF EXISTS `oauth_refresh_token`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `oauth_refresh_token` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `oauth_client_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `token_family_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `parent_refresh_token_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `token_hash` binary(32) NOT NULL,
  `issued_at` datetime(3) NOT NULL,
  `expires_at` datetime(3) NOT NULL,
  `used_at` datetime(3) DEFAULT NULL,
  `revoked_at` datetime(3) DEFAULT NULL,
  `revoke_reason` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `status` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_oauth_refresh_token_hash` (`token_hash`),
  KEY `idx_oauth_refresh_token_family` (`tenant_id`,`token_family_id`,`status`,`expires_at`),
  KEY `idx_oauth_refresh_token_client` (`tenant_id`,`oauth_client_id`,`status`,`expires_at`),
  KEY `fk_oauth_refresh_token_client` (`oauth_client_id`),
  KEY `fk_oauth_refresh_token_family` (`token_family_id`),
  KEY `fk_oauth_refresh_token_parent` (`parent_refresh_token_id`),
  CONSTRAINT `fk_oauth_refresh_token_client` FOREIGN KEY (`oauth_client_id`) REFERENCES `platform_oauth_client` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_oauth_refresh_token_family` FOREIGN KEY (`token_family_id`) REFERENCES `oauth_token_family` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_oauth_refresh_token_parent` FOREIGN KEY (`parent_refresh_token_id`) REFERENCES `oauth_refresh_token` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_oauth_refresh_token_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `oauth_refresh_token`
--

LOCK TABLES `oauth_refresh_token` WRITE;
/*!40000 ALTER TABLE `oauth_refresh_token` DISABLE KEYS */;
/*!40000 ALTER TABLE `oauth_refresh_token` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `oauth_token_family`
--

DROP TABLE IF EXISTS `oauth_token_family`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `oauth_token_family` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `oauth_client_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `session_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `account_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `user_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `scope` varchar(2048) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `authorized_at` datetime(3) NOT NULL,
  `created_at` datetime(3) NOT NULL,
  `expires_at` datetime(3) NOT NULL,
  `revoked_at` datetime(3) DEFAULT NULL,
  `revoke_reason` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `status` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_oauth_token_family_client` (`tenant_id`,`oauth_client_id`,`status`,`expires_at`),
  KEY `idx_oauth_token_family_session` (`tenant_id`,`session_id`,`status`,`expires_at`),
  KEY `idx_oauth_token_family_user` (`tenant_id`,`user_id`,`status`,`expires_at`),
  KEY `fk_oauth_token_family_client` (`oauth_client_id`),
  KEY `fk_oauth_token_family_session` (`session_id`),
  KEY `fk_oauth_token_family_account` (`account_id`),
  KEY `fk_oauth_token_family_user` (`user_id`),
  CONSTRAINT `fk_oauth_token_family_account` FOREIGN KEY (`account_id`) REFERENCES `iam_account` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_oauth_token_family_client` FOREIGN KEY (`oauth_client_id`) REFERENCES `platform_oauth_client` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_oauth_token_family_session` FOREIGN KEY (`session_id`) REFERENCES `iam_session` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_oauth_token_family_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_oauth_token_family_user` FOREIGN KEY (`user_id`) REFERENCES `iam_user` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `oauth_token_family`
--

LOCK TABLES `oauth_token_family` WRITE;
/*!40000 ALTER TABLE `oauth_token_family` DISABLE KEYS */;
/*!40000 ALTER TABLE `oauth_token_family` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `oauth_token_revocation`
--

DROP TABLE IF EXISTS `oauth_token_revocation`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `oauth_token_revocation` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `oauth_client_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `token_hash` binary(32) NOT NULL,
  `token_type` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `revoked_at` datetime(3) NOT NULL,
  `expires_at` datetime(3) DEFAULT NULL,
  `reason` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_oauth_token_revocation_hash` (`tenant_id`,`token_hash`),
  KEY `idx_oauth_token_revocation_lookup` (`tenant_id`,`token_type`,`expires_at`),
  KEY `fk_oauth_token_revocation_client` (`oauth_client_id`),
  CONSTRAINT `fk_oauth_token_revocation_client` FOREIGN KEY (`oauth_client_id`) REFERENCES `platform_oauth_client` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_oauth_token_revocation_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `oauth_token_revocation`
--

LOCK TABLES `oauth_token_revocation` WRITE;
/*!40000 ALTER TABLE `oauth_token_revocation` DISABLE KEYS */;
/*!40000 ALTER TABLE `oauth_token_revocation` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `platform_application`
--

DROP TABLE IF EXISTS `platform_application`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_application` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `code` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `name` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL,
  `application_type` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `owner_org_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `owner_user_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `homepage_url` varchar(512) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `description` varchar(1000) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `status` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_app_tenant_code` (`tenant_id`,`code`),
  UNIQUE KEY `uq_application_tenant_id` (`tenant_id`,`id`),
  UNIQUE KEY `uk_platform_application_id_tenant` (`id`,`tenant_id`),
  CONSTRAINT `fk_application_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `platform_application`
--

LOCK TABLES `platform_application` WRITE;
/*!40000 ALTER TABLE `platform_application` DISABLE KEYS */;
INSERT INTO `platform_application` VALUES ('01J00000000000000000000001','01J00000000000000000000000','platform','Âü∫Á°ÄËÉΩÂäõÂπ≥Âè∞','backend',NULL,NULL,NULL,'Âü∫Á°ÄËÉΩÂäõÂπ≥Âè∞ÂÜÖÂª∫Â∫îÁî®','ACTIVE',1,'2026-11-05 08:14:06.055',NULL,'2026-11-05 08:14:06.055',NULL),('01M6NCECDZ74Q9CRCTG5KG2Y9Q','01J00000000000000000000000','contract_management','ÂêàÂêåÁÆ°ÁêÜÁ≥ªÁªü','web',NULL,NULL,'http://localhost:8081/contract_management/','ÂêàÂêåÂàõÂª∫„ÄÅÂÆ°Êâπ‰∏éÂÆ¢Êà∑ÁÆ°ÁêÜÁ≥ªÁªü','ACTIVE',1,'2026-11-05 08:15:43.552','01M6NCCF26PJBZBZW1T4V0XAFQ','2026-11-05 08:15:43.552','01M6NCCF26PJBZBZW1T4V0XAFQ');
/*!40000 ALTER TABLE `platform_application` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `platform_application_environment`
--

DROP TABLE IF EXISTS `platform_application_environment`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_application_environment` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `environment` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `base_url` varchar(512) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `upstream_url` varchar(512) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `path_prefix` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `issuer_alias` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'platform',
  `metadata` json DEFAULT NULL,
  `status` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_app_environment` (`application_id`,`environment`),
  KEY `idx_app_environment_tenant` (`tenant_id`,`application_id`),
  KEY `idx_app_environment_path_prefix` (`path_prefix`),
  CONSTRAINT `fk_app_environment_application` FOREIGN KEY (`application_id`) REFERENCES `platform_application` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_app_environment_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `chk_platform_application_environment_issuer_alias` CHECK ((`issuer_alias` in (_utf8mb4'platform',_utf8mb4'keycloak')))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `platform_application_environment`
--

LOCK TABLES `platform_application_environment` WRITE;
/*!40000 ALTER TABLE `platform_application_environment` DISABLE KEYS */;
INSERT INTO `platform_application_environment` VALUES ('01J00000000000000000000002','01J00000000000000000000000','01J00000000000000000000001','dev',NULL,NULL,NULL,'platform',NULL,'ACTIVE',1,'2026-11-05 08:14:06.064',NULL,'2026-11-05 08:14:06.064',NULL),('01K3QH7F0P9A4D6B8C2E1F3G5H','01J00000000000000000000000','01J00000000000000000000001','prod',NULL,NULL,NULL,'platform',NULL,'ACTIVE',1,'2026-11-05 08:14:16.461',NULL,'2026-11-05 08:14:16.461',NULL),('01M6NCECDZ1ZXF46Z3VFDWAAVD','01J00000000000000000000000','01M6NCECDZ74Q9CRCTG5KG2Y9Q','dev','http://localhost:8081','http://contract-api:8081','/contract_management','keycloak',NULL,'ACTIVE',1,'2026-11-05 08:15:43.552','01M6NCCF26PJBZBZW1T4V0XAFQ','2026-11-05 08:15:43.552','01M6NCCF26PJBZBZW1T4V0XAFQ');
/*!40000 ALTER TABLE `platform_application_environment` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `platform_application_login_target`
--

DROP TABLE IF EXISTS `platform_application_login_target`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_application_login_target` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `environment_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `target_code` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `name` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL,
  `target_uri` varchar(2048) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `status` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_app_login_target_code` (`environment_id`,`target_code`),
  UNIQUE KEY `uk_app_login_target_uri` (`environment_id`,`target_uri`),
  KEY `idx_app_login_target_resolution` (`tenant_id`,`application_id`,`environment_id`,`status`,`target_code`),
  KEY `fk_app_login_target_application` (`application_id`),
  CONSTRAINT `fk_app_login_target_application` FOREIGN KEY (`application_id`) REFERENCES `platform_application` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_app_login_target_environment` FOREIGN KEY (`environment_id`) REFERENCES `platform_application_environment` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_app_login_target_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `platform_application_login_target`
--

LOCK TABLES `platform_application_login_target` WRITE;
/*!40000 ALTER TABLE `platform_application_login_target` DISABLE KEYS */;
INSERT INTO `platform_application_login_target` VALUES ('01M6NCECDZSYYEGHP8MAA1KZ8A','01J00000000000000000000000','01M6NCECDZ74Q9CRCTG5KG2Y9Q','01M6NCECDZ1ZXF46Z3VFDWAAVD','home','ÂêàÂêåÁÆ°ÁêÜÁ≥ªÁªüÈ¶ñÈ°µ','/contract_management/','ACTIVE',1,'2026-11-05 08:15:43.552','01M6NCCF26PJBZBZW1T4V0XAFQ','2026-11-05 08:15:43.552','01M6NCCF26PJBZBZW1T4V0XAFQ');
/*!40000 ALTER TABLE `platform_application_login_target` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `platform_oauth_backchannel_logout_outbox`
--

DROP TABLE IF EXISTS `platform_oauth_backchannel_logout_outbox`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_oauth_backchannel_logout_outbox` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `oauth_client_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `session_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `subject_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `jti` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `status` varchar(16) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `attempt_count` int unsigned NOT NULL DEFAULT '0',
  `next_attempt_at` datetime(3) NOT NULL,
  `locked_until` datetime(3) DEFAULT NULL,
  `last_error` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci DEFAULT NULL,
  `created_at` datetime(3) NOT NULL,
  `delivered_at` datetime(3) DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_backchannel_outbox_jti` (`jti`),
  UNIQUE KEY `uk_backchannel_outbox_client_session` (`oauth_client_id`,`session_id`),
  KEY `idx_backchannel_outbox_due` (`status`,`next_attempt_at`,`locked_until`),
  CONSTRAINT `fk_backchannel_outbox_client` FOREIGN KEY (`oauth_client_id`) REFERENCES `platform_oauth_client` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `platform_oauth_backchannel_logout_outbox`
--

LOCK TABLES `platform_oauth_backchannel_logout_outbox` WRITE;
/*!40000 ALTER TABLE `platform_oauth_backchannel_logout_outbox` DISABLE KEYS */;
/*!40000 ALTER TABLE `platform_oauth_backchannel_logout_outbox` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `platform_oauth_backchannel_logout_replay`
--

DROP TABLE IF EXISTS `platform_oauth_backchannel_logout_replay`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_oauth_backchannel_logout_replay` (
  `jti` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `audience` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `expires_at` datetime(3) NOT NULL,
  `consumed_at` datetime(3) NOT NULL,
  PRIMARY KEY (`jti`),
  KEY `idx_backchannel_replay_expiry` (`expires_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `platform_oauth_backchannel_logout_replay`
--

LOCK TABLES `platform_oauth_backchannel_logout_replay` WRITE;
/*!40000 ALTER TABLE `platform_oauth_backchannel_logout_replay` DISABLE KEYS */;
/*!40000 ALTER TABLE `platform_oauth_backchannel_logout_replay` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `platform_oauth_backchannel_logout_uri`
--

DROP TABLE IF EXISTS `platform_oauth_backchannel_logout_uri`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_oauth_backchannel_logout_uri` (
  `oauth_client_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `logout_uri` varchar(2048) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `created_at` datetime(3) NOT NULL,
  `updated_at` datetime(3) NOT NULL,
  PRIMARY KEY (`oauth_client_id`),
  CONSTRAINT `fk_oauth_backchannel_logout_uri_client` FOREIGN KEY (`oauth_client_id`) REFERENCES `platform_oauth_client` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `platform_oauth_backchannel_logout_uri`
--

LOCK TABLES `platform_oauth_backchannel_logout_uri` WRITE;
/*!40000 ALTER TABLE `platform_oauth_backchannel_logout_uri` DISABLE KEYS */;
/*!40000 ALTER TABLE `platform_oauth_backchannel_logout_uri` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `platform_oauth_client`
--

DROP TABLE IF EXISTS `platform_oauth_client`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_oauth_client` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `environment_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `client_id` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `client_name` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL,
  `client_type` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `token_auth_method` varchar(64) COLLATE utf8mb4_unicode_ci NOT NULL,
  `access_token_ttl_seconds` int unsigned NOT NULL,
  `refresh_token_ttl_seconds` int unsigned NOT NULL,
  `require_pkce` tinyint(1) NOT NULL DEFAULT '1',
  `status` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_oauth_client_id` (`client_id`),
  KEY `idx_oauth_client_application` (`tenant_id`,`application_id`,`environment_id`,`status`),
  KEY `fk_oauth_client_application` (`application_id`),
  KEY `fk_oauth_client_environment` (`environment_id`),
  CONSTRAINT `fk_oauth_client_application` FOREIGN KEY (`application_id`) REFERENCES `platform_application` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_oauth_client_environment` FOREIGN KEY (`environment_id`) REFERENCES `platform_application_environment` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_oauth_client_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `platform_oauth_client`
--

LOCK TABLES `platform_oauth_client` WRITE;
/*!40000 ALTER TABLE `platform_oauth_client` DISABLE KEYS */;
INSERT INTO `platform_oauth_client` VALUES ('01M6NCECDZ0GS22MEMRHXWDXTB','01J00000000000000000000000','01M6NCECDZ74Q9CRCTG5KG2Y9Q','01M6NCECDZ1ZXF46Z3VFDWAAVD','contract_management-dev-notification-publisher','ÂêàÂêåÁÆ°ÁêÜÁ≥ªÁªü Notification Publisher','service','client_secret_basic',900,0,0,'ACTIVE',1,'2026-11-05 08:15:43.552','01M6NCCF26PJBZBZW1T4V0XAFQ','2026-11-05 08:15:43.552','01M6NCCF26PJBZBZW1T4V0XAFQ'),('01M6NCECDZ1SY0B5NAZDS8GFM5','01J00000000000000000000000','01M6NCECDZ74Q9CRCTG5KG2Y9Q','01M6NCECDZ1ZXF46Z3VFDWAAVD','contract_management-dev-web','ÂêàÂêåÁÆ°ÁêÜÁ≥ªÁªü Web','confidential','client_secret_basic',900,2592000,1,'ACTIVE',1,'2026-11-05 08:15:43.552','01M6NCCF26PJBZBZW1T4V0XAFQ','2026-11-05 08:15:43.552','01M6NCCF26PJBZBZW1T4V0XAFQ'),('01M6NCECDZ2QKWWGT8KK14C1W8','01J00000000000000000000000','01M6NCECDZ74Q9CRCTG5KG2Y9Q','01M6NCECDZ1ZXF46Z3VFDWAAVD','contract_management-dev-catalog-publisher','ÂêàÂêåÁÆ°ÁêÜÁ≥ªÁªü Authorization Catalog Publisher','service','client_secret_basic',900,0,0,'ACTIVE',1,'2026-11-05 08:15:43.552','01M6NCCF26PJBZBZW1T4V0XAFQ','2026-11-05 08:15:43.552','01M6NCCF26PJBZBZW1T4V0XAFQ'),('01M6NCECDZ4JYDFH9YE9V6SPP1','01J00000000000000000000000','01M6NCECDZ74Q9CRCTG5KG2Y9Q','01M6NCECDZ1ZXF46Z3VFDWAAVD','contract_management-dev-crm-contract-link','ÂêàÂêåÁÆ°ÁêÜÁ≥ªÁªü CRM Contract Link Writer','service','client_secret_basic',900,0,0,'ACTIVE',1,'2026-11-05 08:15:43.552','01M6NCCF26PJBZBZW1T4V0XAFQ','2026-11-05 08:15:43.552','01M6NCCF26PJBZBZW1T4V0XAFQ'),('01M6NCECDZD0WH5CFZ9Q6Z4S06','01J00000000000000000000000','01M6NCECDZ74Q9CRCTG5KG2Y9Q','01M6NCECDZ1ZXF46Z3VFDWAAVD','contract_management-dev-crm-contract-reference','ÂêàÂêåÁÆ°ÁêÜÁ≥ªÁªü CRM Contract Reference Reader','service','client_secret_basic',900,0,0,'ACTIVE',1,'2026-11-05 08:15:43.552','01M6NCCF26PJBZBZW1T4V0XAFQ','2026-11-05 08:15:43.552','01M6NCCF26PJBZBZW1T4V0XAFQ'),('01M6NCECDZKCKJWQ5AKN7QSX3D','01J00000000000000000000000','01M6NCECDZ74Q9CRCTG5KG2Y9Q','01M6NCECDZ1ZXF46Z3VFDWAAVD','contract_management-dev-project-integration','ÂêàÂêåÁÆ°ÁêÜÁ≥ªÁªü Project Contract Importer','service','client_secret_basic',900,0,0,'ACTIVE',1,'2026-11-05 08:15:43.552','01M6NCCF26PJBZBZW1T4V0XAFQ','2026-11-05 08:15:43.552','01M6NCCF26PJBZBZW1T4V0XAFQ'),('01M6NCECDZM77Q48DQ4S86KBWT','01J00000000000000000000000','01M6NCECDZ74Q9CRCTG5KG2Y9Q','01M6NCECDZ1ZXF46Z3VFDWAAVD','contract_management-dev-contract-summary','ÂêàÂêåÁÆ°ÁêÜÁ≥ªÁªü Contract Summary Reader','service','client_secret_basic',900,0,0,'ACTIVE',1,'2026-11-05 08:15:43.552','01M6NCCF26PJBZBZW1T4V0XAFQ','2026-11-05 08:15:43.552','01M6NCCF26PJBZBZW1T4V0XAFQ'),('01M6NCECDZQBA30Q58CMQZ0EY3','01J00000000000000000000000','01M6NCECDZ74Q9CRCTG5KG2Y9Q','01M6NCECDZ1ZXF46Z3VFDWAAVD','contract_management-dev-audit-publisher','ÂêàÂêåÁÆ°ÁêÜÁ≥ªÁªü Audit Publisher','service','client_secret_basic',900,0,0,'ACTIVE',1,'2026-11-05 08:15:43.552','01M6NCCF26PJBZBZW1T4V0XAFQ','2026-11-05 08:15:43.552','01M6NCCF26PJBZBZW1T4V0XAFQ'),('01M6NCECDZTTZDGZSN7M1SZ7XH','01J00000000000000000000000','01M6NCECDZ74Q9CRCTG5KG2Y9Q','01M6NCECDZ1ZXF46Z3VFDWAAVD','contract_management-dev-settlement-integration','ÂêàÂêåÁÆ°ÁêÜÁ≥ªÁªü Settlement Contract Ingester','service','client_secret_basic',900,0,0,'ACTIVE',1,'2026-11-05 08:15:43.552','01M6NCCF26PJBZBZW1T4V0XAFQ','2026-11-05 08:15:43.552','01M6NCCF26PJBZBZW1T4V0XAFQ'),('01M6NCECDZW6X3XJ4HHXY070JN','01J00000000000000000000000','01M6NCECDZ74Q9CRCTG5KG2Y9Q','01M6NCECDZ1ZXF46Z3VFDWAAVD','contract_management-dev-opportunity-intake','ÂêàÂêåÁÆ°ÁêÜÁ≥ªÁªü Opportunity Signed Intake','service','client_secret_basic',900,0,0,'ACTIVE',1,'2026-11-05 08:15:43.552','01M6NCCF26PJBZBZW1T4V0XAFQ','2026-11-05 08:15:43.552','01M6NCCF26PJBZBZW1T4V0XAFQ'),('01M6NCECDZX96A7KE83CHFYRYF','01J00000000000000000000000','01M6NCECDZ74Q9CRCTG5KG2Y9Q','01M6NCECDZ1ZXF46Z3VFDWAAVD','contract_management-dev-owner-directory','ÂêàÂêåÁÆ°ÁêÜÁ≥ªÁªü Owner Directory Reader','service','client_secret_basic',900,0,0,'ACTIVE',1,'2026-11-05 08:15:43.552','01M6NCCF26PJBZBZW1T4V0XAFQ','2026-11-05 08:15:43.552','01M6NCCF26PJBZBZW1T4V0XAFQ'),('01M6NCECZ6NRM24B15W7J8VR8C','01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000002','keycloak-broker','Keycloak Broker','confidential','client_secret_basic',900,2592000,0,'ACTIVE',1,'2026-11-05 08:15:44.102','system-keycloak','2026-11-05 08:15:44.102','system-keycloak');
/*!40000 ALTER TABLE `platform_oauth_client` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `platform_oauth_client_credential`
--

DROP TABLE IF EXISTS `platform_oauth_client_credential`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_oauth_client_credential` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `oauth_client_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `credential_type` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `secret_hash` varbinary(255) DEFAULT NULL,
  `public_key_jwk` json DEFAULT NULL,
  `fingerprint` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `valid_from` datetime(3) NOT NULL,
  `valid_until` datetime(3) DEFAULT NULL,
  `revoked_at` datetime(3) DEFAULT NULL,
  `status` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `created_at` datetime(3) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_oauth_credential_fingerprint` (`oauth_client_id`,`fingerprint`),
  CONSTRAINT `fk_oauth_credential_client` FOREIGN KEY (`oauth_client_id`) REFERENCES `platform_oauth_client` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `platform_oauth_client_credential`
--

LOCK TABLES `platform_oauth_client_credential` WRITE;
/*!40000 ALTER TABLE `platform_oauth_client_credential` DISABLE KEYS */;
INSERT INTO `platform_oauth_client_credential` VALUES ('01M6NCECDZ1SBDDRD8Q84QTWVD','01M6NCECDZ0GS22MEMRHXWDXTB','secret',_binary '$2a$10$LrDNFUYvSUPdcsiMzUHS9ugNNjVJwfDWh.pfY6I9ZKIXLQ9Wn4pva',NULL,'0ad08ac61d934020506dbe2d139f082e6a497cf856bb47d849a5270af0473e62','2026-11-05 08:15:43.552',NULL,NULL,'ACTIVE','2026-11-05 08:15:43.552'),('01M6NCECDZ28J0K63MT7XG6D8T','01M6NCECDZX96A7KE83CHFYRYF','secret',_binary '$2a$10$jpn91QKPfksFyfaJDh0PiOBB6wumW3a6etbzHIgsJtOgwDm7O3R5q',NULL,'dd99ebf8f3b7d61b1762e18eeabfee4c6c510310a143ab92554a8a693d0a036e','2026-11-05 08:15:43.552',NULL,NULL,'ACTIVE','2026-11-05 08:15:43.552'),('01M6NCECDZ2GN69TNR2MPQEZH1','01M6NCECDZ1SY0B5NAZDS8GFM5','secret',_binary '$2a$10$vO5h4KpBHD3Me0Lk.lMg4updlQmjNJ598I3pn0LSduDH6M1sCbWai',NULL,'2152b0dc70885d49b0b00f5042b06d00f1730f979d27dfb5fa45891e250257b8','2026-11-05 08:15:43.552',NULL,NULL,'ACTIVE','2026-11-05 08:15:43.552'),('01M6NCECDZ3GDKKPBTZNF0XKQG','01M6NCECDZW6X3XJ4HHXY070JN','secret',_binary '$2a$10$NTONQX1zjvuADoqyUTx6euaMTWO9Drrr7iTkFoOOjDgkDmKfcCUsC',NULL,'36f624692334eda49439f0a2cd838b5a7104809cadef34cb49483e0064bbdfbe','2026-11-05 08:15:43.552',NULL,NULL,'ACTIVE','2026-11-05 08:15:43.552'),('01M6NCECDZ990C3TXDDKP0XFQR','01M6NCECDZQBA30Q58CMQZ0EY3','secret',_binary '$2a$10$EuBWpa7p48RPpRyxkmKz9e1DmKwBbn8E.MgqMlV8016zWKi3CET26',NULL,'0a14b19df7c2bdee32ff97d976d28ec673c1868bba721836252f8614d7839add','2026-11-05 08:15:43.552',NULL,NULL,'ACTIVE','2026-11-05 08:15:43.552'),('01M6NCECDZDJMCC6M8FKS1KK6R','01M6NCECDZTTZDGZSN7M1SZ7XH','secret',_binary '$2a$10$zX5w8TwHKry7SRwuZBMPVO4GaebgsLar3tAL.q91wOL8e8LGUcqjW',NULL,'74d434f1d14237bdb8a8199c222adc373dc582dc1357fea975d2112b80bcde11','2026-11-05 08:15:43.552',NULL,NULL,'ACTIVE','2026-11-05 08:15:43.552'),('01M6NCECDZK9E46GE104XR8PDE','01M6NCECDZD0WH5CFZ9Q6Z4S06','secret',_binary '$2a$10$ru2bwyZ7tHeAq1Kf7uJot.m1GfT6xH1iGI5/Qj23YGD7tq7LRM0KC',NULL,'48601e40c5594ed18fc9b7ccbed4d30b330c52397d2bdf18f2f42f1523c8b288','2026-11-05 08:15:43.552',NULL,NULL,'ACTIVE','2026-11-05 08:15:43.552'),('01M6NCECDZM55MM43M72R6W4M2','01M6NCECDZM77Q48DQ4S86KBWT','secret',_binary '$2a$10$zPoJFZ9rLBpd1EOEClx4suzIzVPGsGS/XGF7L7I6sqKSkcjvXDnqG',NULL,'ca7b4edb9745918fa8bd054f5fc51effd22714b148f0c823fd3f679d14a7a928','2026-11-05 08:15:43.552',NULL,NULL,'ACTIVE','2026-11-05 08:15:43.552'),('01M6NCECDZMGB4H103BTKY2SJ2','01M6NCECDZ2QKWWGT8KK14C1W8','secret',_binary '$2a$10$biqCWWckd.m8lsf2p.YrWuTtbX5VCojn90.D191U6l/3xDvmT7z1u',NULL,'48ad70981af23d79d82952647249ebf53749698acf4d2c61333849a04dd75192','2026-11-05 08:15:43.552',NULL,NULL,'ACTIVE','2026-11-05 08:15:43.552'),('01M6NCECDZXEPVJAJQKNDGHZKJ','01M6NCECDZ4JYDFH9YE9V6SPP1','secret',_binary '$2a$10$qtPuMdeatlZWOckQj5Vs4ekIdoG0CB1A/uVjw.XbLA2cs7sxXIRPm',NULL,'e7183388aa25a74dbde7489796834ae55c50d90df72cec4ec019c2a249c5472f','2026-11-05 08:15:43.552',NULL,NULL,'ACTIVE','2026-11-05 08:15:43.552'),('01M6NCECDZZ1G5953AG7036494','01M6NCECDZKCKJWQ5AKN7QSX3D','secret',_binary '$2a$10$ui34mh423o0f/voM5WfYWOqbnM9XEvflsi8gfX0TZRgoyOEFnxwEG',NULL,'f15564d41925d3ea86717a2b0296cd152112315c8e6db59004e60e632e6f73ae','2026-11-05 08:15:43.552',NULL,NULL,'ACTIVE','2026-11-05 08:15:43.552'),('01M6NCECZ6BBKZV9W60MPK6AFZ','01M6NCECZ6NRM24B15W7J8VR8C','secret',_binary '$2a$10$HlnKvqGndwaYS4S6O.khMu4Q1CfLt9he9VIDvIsF89.QSmiMZSmNO',NULL,'cfd8212022f998a62dbb59f95b4d2fb873665bc10c1e2cd9936059531e0d10e2','2026-11-05 08:15:44.102',NULL,NULL,'ACTIVE','2026-11-05 08:15:44.102');
/*!40000 ALTER TABLE `platform_oauth_client_credential` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `platform_oauth_client_scope`
--

DROP TABLE IF EXISTS `platform_oauth_client_scope`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_oauth_client_scope` (
  `oauth_client_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `scope_code` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  PRIMARY KEY (`oauth_client_id`,`scope_code`),
  CONSTRAINT `fk_oauth_scope_client` FOREIGN KEY (`oauth_client_id`) REFERENCES `platform_oauth_client` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `platform_oauth_client_scope`
--

LOCK TABLES `platform_oauth_client_scope` WRITE;
/*!40000 ALTER TABLE `platform_oauth_client_scope` DISABLE KEYS */;
INSERT INTO `platform_oauth_client_scope` VALUES ('01M6NCECDZ0GS22MEMRHXWDXTB','notification.ingest'),('01M6NCECDZ1SY0B5NAZDS8GFM5','openid'),('01M6NCECDZ1SY0B5NAZDS8GFM5','profile'),('01M6NCECDZ2QKWWGT8KK14C1W8','authorization.catalog.sync'),('01M6NCECDZ4JYDFH9YE9V6SPP1','opportunity.signed.write'),('01M6NCECDZD0WH5CFZ9Q6Z4S06','customer.contract_reference.read'),('01M6NCECDZKCKJWQ5AKN7QSX3D','project.contract.import'),('01M6NCECDZM77Q48DQ4S86KBWT','contract.summary.read'),('01M6NCECDZQBA30Q58CMQZ0EY3','audit.ingest'),('01M6NCECDZTTZDGZSN7M1SZ7XH','settlement.contract.ingest'),('01M6NCECDZW6X3XJ4HHXY070JN','opportunity.signed.write'),('01M6NCECDZX96A7KE83CHFYRYF','owner_directory.read'),('01M6NCECZ6NRM24B15W7J8VR8C','openid'),('01M6NCECZ6NRM24B15W7J8VR8C','profile');
/*!40000 ALTER TABLE `platform_oauth_client_scope` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `platform_oauth_grant_type`
--

DROP TABLE IF EXISTS `platform_oauth_grant_type`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_oauth_grant_type` (
  `oauth_client_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `grant_type` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  PRIMARY KEY (`oauth_client_id`,`grant_type`),
  CONSTRAINT `fk_oauth_grant_type_client` FOREIGN KEY (`oauth_client_id`) REFERENCES `platform_oauth_client` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `platform_oauth_grant_type`
--

LOCK TABLES `platform_oauth_grant_type` WRITE;
/*!40000 ALTER TABLE `platform_oauth_grant_type` DISABLE KEYS */;
INSERT INTO `platform_oauth_grant_type` VALUES ('01M6NCECDZ0GS22MEMRHXWDXTB','client_credentials'),('01M6NCECDZ1SY0B5NAZDS8GFM5','authorization_code'),('01M6NCECDZ1SY0B5NAZDS8GFM5','refresh_token'),('01M6NCECDZ2QKWWGT8KK14C1W8','client_credentials'),('01M6NCECDZ4JYDFH9YE9V6SPP1','client_credentials'),('01M6NCECDZD0WH5CFZ9Q6Z4S06','client_credentials'),('01M6NCECDZKCKJWQ5AKN7QSX3D','client_credentials'),('01M6NCECDZM77Q48DQ4S86KBWT','client_credentials'),('01M6NCECDZQBA30Q58CMQZ0EY3','client_credentials'),('01M6NCECDZTTZDGZSN7M1SZ7XH','client_credentials'),('01M6NCECDZW6X3XJ4HHXY070JN','client_credentials'),('01M6NCECDZX96A7KE83CHFYRYF','client_credentials'),('01M6NCECZ6NRM24B15W7J8VR8C','authorization_code'),('01M6NCECZ6NRM24B15W7J8VR8C','refresh_token');
/*!40000 ALTER TABLE `platform_oauth_grant_type` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `platform_oauth_post_logout_redirect_uri`
--

DROP TABLE IF EXISTS `platform_oauth_post_logout_redirect_uri`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_oauth_post_logout_redirect_uri` (
  `oauth_client_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `post_logout_redirect_uri` varchar(2048) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `created_at` datetime(3) NOT NULL,
  PRIMARY KEY (`oauth_client_id`,`post_logout_redirect_uri`),
  CONSTRAINT `fk_oauth_post_logout_redirect_client` FOREIGN KEY (`oauth_client_id`) REFERENCES `platform_oauth_client` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `platform_oauth_post_logout_redirect_uri`
--

LOCK TABLES `platform_oauth_post_logout_redirect_uri` WRITE;
/*!40000 ALTER TABLE `platform_oauth_post_logout_redirect_uri` DISABLE KEYS */;
/*!40000 ALTER TABLE `platform_oauth_post_logout_redirect_uri` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `platform_oauth_redirect_uri`
--

DROP TABLE IF EXISTS `platform_oauth_redirect_uri`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_oauth_redirect_uri` (
  `oauth_client_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `redirect_uri` varchar(2048) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `created_at` datetime(3) NOT NULL,
  PRIMARY KEY (`oauth_client_id`,`redirect_uri`),
  CONSTRAINT `fk_oauth_redirect_uri_client` FOREIGN KEY (`oauth_client_id`) REFERENCES `platform_oauth_client` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `platform_oauth_redirect_uri`
--

LOCK TABLES `platform_oauth_redirect_uri` WRITE;
/*!40000 ALTER TABLE `platform_oauth_redirect_uri` DISABLE KEYS */;
INSERT INTO `platform_oauth_redirect_uri` VALUES ('01M6NCECDZ1SY0B5NAZDS8GFM5','http://localhost:8081/contract_management/auth/callback','2026-11-05 08:15:43.552'),('01M6NCECZ6NRM24B15W7J8VR8C','http://localhost:18090/realms/basic-platform/broker/basic-platform/endpoint','2026-11-05 08:15:44.102');
/*!40000 ALTER TABLE `platform_oauth_redirect_uri` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `platform_public_transport_resource`
--

DROP TABLE IF EXISTS `platform_public_transport_resource`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_public_transport_resource` (
  `transition_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `resource_type` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `resource_id` varchar(191) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `environment_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `source_value` varchar(2048) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `target_value` varchar(2048) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `created_at` datetime(3) NOT NULL,
  PRIMARY KEY (`transition_id`,`resource_type`,`resource_id`,`source_value`),
  KEY `idx_public_transport_resource_environment` (`environment_id`,`resource_type`),
  CONSTRAINT `fk_public_transport_resource_transition` FOREIGN KEY (`transition_id`) REFERENCES `platform_public_transport_transition` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `platform_public_transport_resource`
--

LOCK TABLES `platform_public_transport_resource` WRITE;
/*!40000 ALTER TABLE `platform_public_transport_resource` DISABLE KEYS */;
/*!40000 ALTER TABLE `platform_public_transport_resource` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `platform_public_transport_session_cap`
--

DROP TABLE IF EXISTS `platform_public_transport_session_cap`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_public_transport_session_cap` (
  `transition_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `session_table` enum('iam_session','oauth_token_family','oauth_refresh_token') CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `session_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `original_expires_at` datetime(3) NOT NULL,
  `capped_expires_at` datetime(3) NOT NULL,
  `created_at` datetime(3) NOT NULL,
  PRIMARY KEY (`transition_id`,`session_table`,`session_id`),
  KEY `idx_public_transport_session_cap_session` (`session_table`,`session_id`),
  CONSTRAINT `fk_public_transport_session_cap_transition` FOREIGN KEY (`transition_id`) REFERENCES `platform_public_transport_transition` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `chk_public_transport_session_cap_order` CHECK ((`original_expires_at` >= `capped_expires_at`))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `platform_public_transport_session_cap`
--

LOCK TABLES `platform_public_transport_session_cap` WRITE;
/*!40000 ALTER TABLE `platform_public_transport_session_cap` DISABLE KEYS */;
/*!40000 ALTER TABLE `platform_public_transport_session_cap` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `platform_public_transport_state`
--

DROP TABLE IF EXISTS `platform_public_transport_state`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_public_transport_state` (
  `id` tinyint unsigned NOT NULL,
  `state` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `active_mode` varchar(8) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `desired_mode` varchar(8) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `platform_origin` varchar(512) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `sso_origin` varchar(512) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `target_platform_origin` varchar(512) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `target_sso_origin` varchar(512) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `active_transition_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `drain_until` datetime(3) DEFAULT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `updated_at` datetime(3) NOT NULL,
  PRIMARY KEY (`id`),
  CONSTRAINT `chk_public_transport_active_mode` CHECK ((`active_mode` in (_utf8mb4'HTTP',_utf8mb4'HTTPS'))),
  CONSTRAINT `chk_public_transport_desired_mode` CHECK ((`desired_mode` in (_utf8mb4'HTTP',_utf8mb4'HTTPS'))),
  CONSTRAINT `chk_public_transport_singleton` CHECK ((`id` = 1)),
  CONSTRAINT `chk_public_transport_state` CHECK ((`state` in (_utf8mb4'HTTP',_utf8mb4'ENABLING_HTTPS',_utf8mb4'HTTPS',_utf8mb4'DISABLING_HTTPS')))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `platform_public_transport_state`
--

LOCK TABLES `platform_public_transport_state` WRITE;
/*!40000 ALTER TABLE `platform_public_transport_state` DISABLE KEYS */;
/*!40000 ALTER TABLE `platform_public_transport_state` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `platform_public_transport_transition`
--

DROP TABLE IF EXISTS `platform_public_transport_transition`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_public_transport_transition` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `from_mode` varchar(8) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `target_mode` varchar(8) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `state` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `phase` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `source_platform_origin` varchar(512) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `target_platform_origin` varchar(512) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `source_sso_origin` varchar(512) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `target_sso_origin` varchar(512) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `certificate_fingerprint` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `certificate_not_after` datetime(3) DEFAULT NULL,
  `drain_until` datetime(3) DEFAULT NULL,
  `failure_stage` varchar(64) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `failure_message` varchar(1000) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `rollback_result` varchar(1000) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `started_at` datetime(3) NOT NULL,
  `completed_at` datetime(3) DEFAULT NULL,
  `failed_at` datetime(3) DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_public_transport_transition_state` (`state`,`phase`,`updated_at`),
  CONSTRAINT `chk_public_transport_transition_mode` CHECK (((`from_mode` in (_utf8mb4'HTTP',_utf8mb4'HTTPS')) and (`target_mode` in (_utf8mb4'HTTP',_utf8mb4'HTTPS'))))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `platform_public_transport_transition`
--

LOCK TABLES `platform_public_transport_transition` WRITE;
/*!40000 ALTER TABLE `platform_public_transport_transition` DISABLE KEYS */;
/*!40000 ALTER TABLE `platform_public_transport_transition` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `platform_schema_migration`
--

DROP TABLE IF EXISTS `platform_schema_migration`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_schema_migration` (
  `version` bigint unsigned NOT NULL,
  `name` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `checksum` binary(32) NOT NULL,
  `applied_at` datetime(3) NOT NULL,
  PRIMARY KEY (`version`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `platform_schema_migration`
--

LOCK TABLES `platform_schema_migration` WRITE;
/*!40000 ALTER TABLE `platform_schema_migration` DISABLE KEYS */;
INSERT INTO `platform_schema_migration` VALUES (1,'create_tenant',_binary 'D|Q¨à T\‘#‚íî©:´º^>àh@_S˘—µ4\Z','2026-11-05 08:14:03.394'),(2,'create_application_registry',_binary '–ï\ˆhëä}\¬7∂Ö,˛BWyí;ã≤®/\ÁE5ì','2026-11-05 08:14:03.471'),(3,'create_identity',_binary 'w5\\Õ|\Ã≤Üá\–%\Úõ\ÂQ\ﬂ˚8nUﬁ•%\Â≠¸i','2026-11-05 08:14:03.883'),(4,'create_organization',_binary '\ﬁ\Òä;\‚Z€à\Ô\◊I\ÍÆ\ÿ\ÔÜpŸâ`\—j1\ƒX\‘@\Œ¡∏\ ','2026-11-05 08:14:04.164'),(5,'create_oauth_clients',_binary 'ë\ÍV#h†€ñ/-\ƒ\Àws\„EìèâR\Óßqzâﬁì\ZR','2026-11-05 08:14:04.555'),(6,'create_authorization',_binary 'ß)\„\ﬁﬂÇ\ÿOs®_\r¿ä\‡\'æyãL.\‡ç\Õﬂúj)ôd\n','2026-11-05 08:14:05.057'),(7,'create_audit',_binary 'π#d\Ûo∑¿é[:@	(n\“¯\‘\ÈbPpÇΩ¡`\“\Á','2026-11-05 08:14:05.251'),(8,'create_configuration',_binary '\'b$Éï3qœ∏≥0j\‘\ŸGD\Ó\ B\Ú&<\…	s\s¶','2026-11-05 08:14:05.688'),(9,'create_file_storage_metadata',_binary '\Ìπ\'ﬁ§/\Ón≤ïhö\Âyb{_\\Ü±\ÿ\ﬂ\€o#`','2026-11-05 08:14:05.900'),(10,'create_async_job',_binary 'Jk\”P\’I‘É3ﬂ¨∂zíKX¡ˇwûéH\◊ˇ£ö<7','2026-11-05 08:14:06.036'),(11,'seed_platform_defaults',_binary '\÷!Ω\À\‘\∆A\Á\ÿ2\Ì¶\∆\—‰ª™\Á#j¨Le\Ûß\P','2026-11-05 08:14:06.190'),(12,'extend_audit_and_configuration_storage',_binary 'hE?\Â$\ˆ~ExKyø\‘~ﬂØêàQ≈í›£4h\‚\¬\ÿRF','2026-11-05 08:14:06.779'),(13,'add_async_job_export_file',_binary '&\r#©ø\Á;\ˆv/∂v\'´\‡n¯«êõ\“{\·Efá—°','2026-11-05 08:14:06.982'),(14,'create_login_security',_binary 'éﬂ∏1öá(SàÅ\ÏvãßamÜª˛\Ù†\Ë,üº\ \◊w)∞','2026-11-05 08:14:07.204'),(15,'create_settings_and_dictionary',_binary '\√ˇ‰à≥∏\Âfí\»R\‡\Œ>\⁄G¥äè\Ì\◊.≠`4Oì=†π','2026-11-05 08:14:07.628'),(16,'create_iam_bootstrap_state',_binary '\˜†Ç\“8˛9ÉaÇ\Á\Ã\Õ\‡O\ŸNÄô\◊vO¡ä\‰\è\“','2026-11-05 08:14:07.749'),(17,'add_account_lifecycle_permissions',_binary 'e¬£\ÎçFä\◊&]QRïô¬§m\Ûã∏∑‡§∫ˇ1¡]\÷\‚','2026-11-05 08:14:07.949'),(18,'add_application_registry_management_permissions',_binary 'o¿Ç:Ω˘Äæqi+\◊)=|\Œn.∆è£\“r|M\nò∏Æ8','2026-11-05 08:14:07.965'),(19,'create_oidc_protocol',_binary 'Ü\Ã\ﬂIµá\œ∏#\√G\Û\Î,…ù˝Ÿ≤z-XE\\éõ','2026-11-05 08:14:08.429'),(20,'create_identity_enhancements',_binary '5W\Í\„C	2{#\Ë\˜¬É{H:W4\˜óñ\“YF\"â\Á','2026-11-05 08:14:09.333'),(21,'add_identity_enhancement_permissions',_binary 'T;\◊˛\¬\" °\0B®˚†ñ/ú™S:$ä\‚\√o\÷','2026-11-05 08:14:09.376'),(22,'create_notification_delivery',_binary 'ú\'^j!sX\Ì\ƒmDë\—,\\Xp\¬˘è\‹5/o⁄°|8','2026-11-05 08:14:09.789'),(23,'create_mfa_login_pre_auth',_binary 'EÎåû\√¿&G•Tv\Óü\ÃK>Ç\r d≠T\ƒe∫\Ÿ{','2026-11-05 08:14:09.889'),(24,'create_mfa_step_up_grant',_binary '¨4™LñΩDN˚=öé<\Ò\Ìˇï%3Ñ˙\ÀòW∞\n˚å','2026-11-05 08:14:10.029'),(25,'add_federated_identity_provider_runtime_configuration',_binary 'må≥˛\"\r¢4uJÑ\∆\⁄ \ÿ\⁄V5b\‘SÅ±ÿõ7˝`ˇ','2026-11-05 08:14:10.302'),(26,'create_federated_login_state',_binary 'Iæ∑ù\⁄\÷\Zu\¬F DLáâè1k\\~ªª@≤©\¬\5','2026-11-05 08:14:10.336'),(27,'create_application_login_target',_binary '[\Ú†\rpˇk\ÿ\Ô?\·§\ıi\·m\Î\Ÿ\¬YE\Õ˘\ˆ\·','2026-11-05 08:14:10.500'),(28,'add_audit_correlation_id',_binary '™Èöå\ƒeê¨öëãå©\ L\È.é\»\"9±\…\’Qb$\˜%%','2026-11-05 08:14:10.598'),(29,'create_audit_ingestion_receipt',_binary 'SDV¸GXÜH\÷ ÍÜ∞yA®Ø\Ë[%[ª\ÒH™\Œ\›\◊g','2026-11-05 08:14:10.896'),(30,'allow_null_issuer_for_dingtalk_qr_provider',_binary '\«\œ\…G¡\ˆi\ÊJ\ıŒé£ñ∂àΩs\ÓR¡˙9Z>!Ñ˛','2026-11-05 08:14:11.004'),(31,'create_dingtalk_qr_login_state',_binary '±$RØ\Ù∫à60=Uf\rñåDêY¯†∂^\Á+\Íè\…R~∏\Ô','2026-11-05 08:14:11.092'),(32,'create_audit_operations',_binary '¡∆±Œ¨\Ì\»t($â\‰ˇ=yÀë-Gãπs%','2026-11-05 08:14:11.497'),(33,'create_observability_alerts',_binary '\ıN’∑b`\Úº[\—k>äíÁ¨çuUìïP?ª≥®\‚6\∆L','2026-11-05 08:14:11.713'),(34,'seed_platform_operations_permissions',_binary '(¯äI{§	AQ=2tdqÜÀßè\√%\‡ZMêAZ®‘§H','2026-11-05 08:14:11.806'),(35,'add_environment_upstream_and_path_prefix',_binary '˝ü§\È\r\n\‘}ÉÜëW\Ùci\ˆ˚\Ó\—\Õ\·∆µ_¿™áB\È','2026-11-05 08:14:12.114'),(36,'add_user_delete_permission',_binary '#U6ã\‹\Í}\…;äΩH\⁄\Ó\›\¬5ä6\·6~ypfqQ\n§}','2026-11-05 08:14:12.118'),(37,'seed_platform_user_role',_binary 'j¸•Iò\Ÿ\·V`\È\Ãˇ∆å_g.t-\‘\·\È1\ÒFe@ôIüI\Ÿ','2026-11-05 08:14:12.124'),(38,'remove_audit_operations_module',_binary '5\ˆ\–Wª¶é\Ùﬂát\ƒ0\À_ìKè}hXì\Ì\'é\ƒ','2026-11-05 08:14:12.135'),(39,'add_login_idle_timeout_policy',_binary 'ItRêÜ?6C#¨ñeD$⁄Å\ÉÕ¢.8ií-UfVX','2026-11-05 08:14:12.168'),(40,'remove_risk_and_observability_modules',_binary '\Œ9åívIV\‡\ÈäØ⁄∏\¬\Èr/q˝[\Ë\¬¡ë+','2026-11-05 08:14:12.382'),(41,'add_account_valid_until',_binary '\Zi+Œ∫g\ÿ\∆u{Õ•\Û+\Új◊Ø|5ò\Ÿváè\›Kºë∫','2026-11-05 08:14:12.642'),(42,'add_session_last_interactive_at',_binary 'ñaX\›-´o\r#dU(á\Ë4∑®∏]-\‹Sû\—\n¶\Ï\ˆ^','2026-11-05 08:14:12.872'),(43,'create_contract_access',_binary '*\À(\¬ió@4\Û\Û\Õ^w≤¿ øÑù≠ïÅ+†1\”\∆\Ú©í','2026-11-05 08:14:13.001'),(44,'enforce_single_account_session',_binary '¸\‹^ŸûF,9Æk\"\ﬁmµ\Óh+èESyFÖÅeC','2026-11-05 08:14:13.007'),(45,'register_contract_management',_binary '&\\,±Yi¢la´<¥pZ\v¯¯¡\Ú\ı†há®\–\ÊPáv','2026-11-05 08:14:13.080'),(46,'update_contract_management_portal_target',_binary '˛\ˆ∞E\p\ÈÇz´g\‚2∂YÂ†∑±PMcw\¢GÑ8èò™','2026-11-05 08:14:13.106'),(47,'seed_default_business_positions',_binary 'ûØ∑Ò∏±®yôe∑\Ÿ\ÛH£b◊£¨4™\’˘è;\ V2§','2026-11-05 08:14:13.126'),(48,'repair_user_delete_permission',_binary 'clbF˘∂\—~[\ﬂDj∫\„\ÿ\ﬁLC\Î\nÉ\—e®pB\‹\‡','2026-11-05 08:14:13.160'),(49,'backfill_default_organization_positions',_binary 'u≠\ˆW\rà?p˙˙ì	`·ïÇC#ôó\Ìw\Œ\–]$ìï\¬\Îæ','2026-11-05 08:14:13.167'),(50,'mark_deleted_users_and_release_account_names',_binary 'û\Ÿ7\∆\Î\Ù\Ó(dAj†€†	ÕÆP\‚\ˆ\ﬂ}ìé”πÉ≤','2026-11-05 08:14:13.326'),(51,'backfill_deleted_users_from_audit',_binary '\'B»Ç|\√.\‰˝∂ã\ÎF\Ì\Ía*xû1É\Â\Ò\r=˚3\ÒQ','2026-11-05 08:14:13.328'),(52,'standardize_contract_management_identity',_binary 'u|û\ﬂ\·§ã&\Zø§gBµ\·;-V\ÀcAh¢çjrïo:','2026-11-05 08:14:13.350'),(53,'add_application_environment_delete_permission',_binary 'x=\√\0Dm1òèîè\ﬁ`D|πe\ƒLn#Üûî\‰S∫`(.','2026-11-05 08:14:13.383'),(54,'disable_unsupported_scoped_role_bindings',_binary '(«Ω4\ÎÂ¨µ\”\»	\ÛQ\Ò\ˆ\Óôfl8ì2ßUa\‰ø\‰b','2026-11-05 08:14:13.394'),(55,'enforce_organization_tenant_integrity',_binary 'ˇ$öR∂xàπö\Èm\Ÿ\‚—ô\Î:‹é_ã+Ñ£L>òc\Ó\»','2026-11-05 08:14:14.449'),(56,'add_organization_update_delete_permissions',_binary 't\»7~ôW\“ÑçóK{A\Ù\"ä\‚F\Ôs\'sTç0@~\Îq','2026-11-05 08:14:14.466'),(57,'align_contract_management_integrated_frontend',_binary 'u|û\ﬂ\·§ã&\Zø§gBµ\·;-V\ÀcAh¢çjrïo:','2026-11-05 08:14:14.474'),(58,'create_authorization_catalog_metadata',_binary '≠.±\Ú\œ˚.è$ó‹¥àæ\0J≤†⁄∞5èsQ\’\Õ\Ù(|','2026-11-05 08:14:14.498'),(59,'migrate_legacy_authorization',_binary 'æƒÖA7‚∂ê=Ü≤\Ÿ0¿f7¢Ç\Ï\"I`\œ\·{Ω:0◊ä\Ú','2026-11-05 08:14:14.513'),(60,'standardize_contract_management_identity_all_environments',_binary '\ÚgC\Á\”b\ƒX°\·©p\”≤\≈7ZÇf9™1+%c±}','2026-11-05 08:14:14.521'),(61,'create_position_authorization_templates',_binary '®\‹¿\Òõ†Aiô\–\Z\»+\¬3ø∑\02\–\"\'5åPØ','2026-11-05 08:14:14.723'),(62,'create_application_authorization_catalog_policy',_binary ')q\ˆ\rtg\ˆ&\ÔR≥¸—ÇnRyK\'ék\ﬁ.ˇóeÖê','2026-11-05 08:14:14.740'),(63,'add_catalog_claims_role_config_hash',_binary '\„¡o@ff\Ù`pòˇ\»\ÒoF2\⁄%\ˆ\Êæ\ÙΩäNlÏÜ¶Ñ','2026-11-05 08:14:14.770'),(64,'add_position_delete_permission',_binary 'v2”çß¿Ω“Ø\Û\ı1ñ\ÏÄ+\r®l\ÔÖ*c=0∂\Ë3É','2026-11-05 08:14:14.776'),(65,'complete_organization_tenant_integrity',_binary '\n+\bú\Á\‚Åzgåz:VBΩLr`öw•b1\‰õd6\·å','2026-11-05 08:14:14.982'),(66,'retire_unreferenced_default_positions',_binary 'F§çV∂?¨Ærº$+<LL#,xwIâ8\Ïr3ªi\…','2026-11-05 08:14:14.988'),(67,'create_subsystem_deployment_state',_binary 'eûº_\Ÿ\rO\Ÿ.ö:™e¯à•\Î\¬j\…¸@9ôr]\‚´\ı','2026-11-05 08:14:15.017'),(68,'add_pms_person_identity',_binary '\\éô©J\	d≤E\Ûóíd$∑\⁄\ÏdtòF>\r\€«ô\Ù','2026-11-05 08:14:15.070'),(69,'create_external_customer_identity',_binary '\Ã˘\‡˛7\ﬁ\ıbm°ò	\Î;E8-H.ô£¢uø`ìQ4∫','2026-11-05 08:14:15.134'),(70,'reserve_external_customer_login_accounts',_binary 'ÎùàŸãÑB$åv&\‡\≈\‚O8’πTæ°√ªc\œ\“\÷M\…\∆','2026-11-05 08:14:15.136'),(71,'enforce_external_customer_login_account_integrity',_binary 'x(ò+-\‡˝e˝™Ø\ˆ„®ì7ñ§\Ô^≈Øo§\†1\'ô','2026-11-05 08:14:15.228'),(72,'create_settings_access',_binary 'ùﬂ∂∞\ÎÜ\Ô\√…ΩdüB˙4¡ßOHIwE\√sµ\“\À\≈vWû','2026-11-05 08:14:15.245'),(73,'persist_subsystem_initial_administrator',_binary 'V(fVÕ¨O%{›≠\Ô\”\Ó7\∆5\È\"r\rò.2ít','2026-11-05 08:14:15.299'),(74,'seed_subsystem_lifecycle_notifications',_binary '/\÷=<0’¥{\Â\‰\»åSDãFA¸\…\Ô–´<\…7(E#','2026-11-05 08:14:15.309'),(75,'create_subsystem_service_instances',_binary 'éöfõ\≈v4:j\Ó\Ã—Å:3Ω\‹Ng7ªáπe.¿Z£\˜v','2026-11-05 08:14:15.336'),(76,'create_role_inheritance_mappings',_binary '?\ZÇ$à≠©ßE∂V†\Ÿ\ËrölD\‡é+®¢◊éã\–\œ|i','2026-11-05 08:14:15.366'),(77,'create_personnel_change_request',_binary '\Â5π\˜€Ø\«Qò\nh°B?∆øFnæ\‹\r\Ùû.πJ)9','2026-11-05 08:14:15.385'),(78,'create_keycloak_authorization_projection',_binary '=º9F\—u\rc\Œ8©,.Ara\ÀÃë2ÆâæHë\ÿ^\«wà','2026-11-05 08:14:15.423'),(79,'create_keycloak_application_client_mapping',_binary '\˜\ÔK\Ÿi4Ç\\ï°;6Äµ˘\ro*∂\’g£˘\÷dÃ†ªC','2026-11-05 08:14:15.444'),(80,'add_keycloak_projection_environment',_binary 'Ÿ∑∑P\ﬂcZ\ NT≤\Íµ>ZGòxA‹ñ\Ì3mFpl÷âÆ','2026-11-05 08:14:15.509'),(81,'keycloak_projection_environment_primary_key',_binary '¢$π|»ù’±.ïY\ÿ\÷∆™-\·á=˛µ_[∫\∆','2026-11-05 08:14:15.538'),(82,'create_keycloak_switch_readiness',_binary '\…Ωc4+±\–\Ù\–?xπ™8Wb\›\¬i\'\ˆA\Û9∫h\ﬁ\¬','2026-11-05 08:14:15.604'),(83,'keycloak_authorization_backfill',_binary 'à¸c;òŒ•ß!¶äjÖõ0YLáπæ\Èv\“v\—;','2026-11-05 08:14:15.638'),(84,'fix_keycloak_broker_pkce',_binary '‰Å©°$≤Ü/¢\ÕGnè∆é\◊#\·,±\r\≈lZ∏M\…§Ü','2026-11-05 08:14:15.640'),(85,'create_personnel_handover_items',_binary 'µ-æ\ﬁ`åæ¸€êó8ß˙ÉÆ^96?3\ÒR\Ï\rã˙d','2026-11-05 08:14:15.660'),(86,'seed_personnel_change_notifications',_binary '\ÿ9ye\˜I4\0,Y%¸\ﬂ\Ò\Ãnyc\Zy\◊\÷0 $\ı	å\Ó','2026-11-05 08:14:15.666'),(87,'add_account_external_subject_id',_binary 'B^\Ù©7í\«¡\0\Ú—∏E±\ˆÅNb(5Z\À\‡˙\Œ','2026-11-05 08:14:15.744'),(88,'constrain_application_environment_issuer_alias',_binary '¢]˛U^H\’]XTLGE: ∑oP\Î8;óSZ\Ì\ÂAøÉ\˜\Z','2026-11-05 08:14:15.847'),(89,'create_keycloak_cutover_lifecycle',_binary 'Ä¸\‚.T\”*É\"Y\Èvt\…6$±\n\—d%˝6\0ø\◊9','2026-11-05 08:14:15.886'),(90,'bind_keycloak_readiness_to_client_configuration',_binary '°8ÉIe\‰=q@ \Â\Ãˇe@˝∑∞I!æX©\“\ƒkÖLY|q','2026-11-05 08:14:15.979'),(91,'create_external_customer_binding',_binary 'Ω\Ã æÖ\Œëk`?í=\›!âi\0t\È\«R∆™\Ã-','2026-11-05 08:14:16.060'),(92,'expand_audit_event_type',_binary '#œëC\÷\Ò^0|Méj}á?\‰†h7œ∞\Ô9!y4\XC¯','2026-11-05 08:14:16.068'),(93,'create_notification_event_inbox',_binary 'Øi9\0m\Á‹ôä!8\Ó0!\€\Á!TC|πh\ﬁ\r\Ë\Õmñ','2026-11-05 08:14:16.459'),(94,'seed_platform_production_environment',_binary '…´ü,°nó_¥N\Ô\ËM\Â~r¨Ömõ¯§\◊5≤W(kHã\n∏','2026-11-05 08:14:16.463'),(95,'add_subsystem_manifest_drift_state',_binary 'i%0\ÒL¢tSäoÑ\ÒLfóy≤\ÓÜhc!ë®l','2026-11-05 08:14:16.516'),(96,'normalize_file_gateway_states',_binary '\«ßÑùES\\<â˛:\√¡â\ıò€Çùt\“[{BY<','2026-11-05 08:14:16.550'),(97,'add_file_binding_permission',_binary 'GüF’åäh\'¿p\ \Û\‹I;Æ©≥kôÑ\ﬁ+\”\Àl\À','2026-11-05 08:14:16.554'),(98,'add_authorization_catalog_compatibility_window',_binary 'If±å;ëP\ﬂ\ˆ¡ø1^\“\Êˇ˚ú\«Œ¢6¡8ûB	9','2026-11-05 08:14:16.607'),(99,'extend_async_job_reliability',_binary 'ÄÄ4\Ìs•a\∆\”$\";\Ã\\àd*`¸Ñ*g\»\∆]≠X','2026-11-05 08:14:16.667'),(100,'oidc_backchannel_logout',_binary '\›¿o6+o\€\”˛≠J8\–+A\–\ƒBì7è9\ˆsv\ÂF±9','2026-11-05 08:14:16.712'),(101,'create_tenant_authorization_clone',_binary 'ûN\Í†AQ\nW&h*{.g:T\ÚwÕ¨$Œ∞S\Â_HZˇ£(','2026-11-05 08:14:16.732'),(102,'add_keycloak_projection_user_enabled',_binary '\‹4\ÚHq¥ª:É∑¥Kt˙¯@\À0sS®4h>£§','2026-11-05 08:14:16.770'),(103,'restore_uninitialized_bootstrap_position',_binary '¢	ê\ÔØ\‰b˘\˙{≈µãõyò¥\Ó\\!\0≤ë\È6\Ú¡','2026-11-05 08:14:16.775'),(104,'complete_identity_expiry_lifecycle',_binary 'RÅX<W>F\\®C\ÍLì\·\Ò#MÜ+wÜ{/ZQÇH3~','2026-11-05 08:14:16.885'),(105,'disable_unimplemented_email_notifications',_binary 'X\˜•U\\Öé\÷U/\Ëh∑\√k>\Â®FΩs˚∑R+¡mõl§x','2026-11-05 08:14:16.891'),(106,'create_public_transport_coordinator',_binary '≤1\Èˇù.\Ì\·\ıî\÷\ÔNºGé\ıyIïRQí#\˜ñö§F','2026-11-05 08:14:16.938'),(107,'complete_personnel_change_audit',_binary 'Jz\Úò\œ\0πµJ¿M=(\’{∑†n∏π8\”\—Ç\Í\›\œ','2026-11-05 08:14:16.968'),(108,'create_personnel_change_transition_history',_binary '\√\‘bóë|\»:i!õ\˜c£NZÔáØ®!\"‘ê','2026-11-05 08:14:17.022'),(109,'seed_cross_tenant_clone_permission',_binary 'Xm€õª≠êP.Ø\‡]q vG\›g:øyghì\≈I','2026-11-05 08:14:17.032'),(110,'align_configuration_namespace_tenant',_binary '~I\“oqè≤?\Ò\‰˛´Ø»ô[\n“ê\Ô3¨ue\€','2026-11-05 08:14:17.121'),(111,'retire_legacy_contract_development_environment',_binary ':eîâLL∫\⁄ÿà∂!ù˚üms\‹\\∞Jt:%Bù±Y','2026-11-05 08:14:17.139'),(112,'repair_customer_portal_initial_administrator',_binary 'o\‡ù8´\Ò!∑Üf\‡ìÄ\Î\Ì\0\–¢ßó\„f6\ZUúà','2026-11-05 08:14:17.142'),(113,'notification_reminder_visibility',_binary 'Ω¥§ÿÅß\2†\Ôm.æ©Z\rf∏ó-\Â∏\√8uäÀçö\ÙÅ','2026-11-05 08:14:17.180'),(114,'add_dictionary_delete_permissions',_binary '\‘*ÉXò\€r\Íh±Ä∫¥à†\›KI\ŒF\\d\ 7_\‚\Õ2','2026-11-05 08:14:17.191'),(115,'seed_business_dictionaries',_binary 'æ\ÓA∂è\ÌOŒ©Öò=®º∏\"∏\"õáZòM\’Níuêy','2026-11-05 08:14:17.200'),(116,'create_commercial_license_management',_binary '\Î_ñ:èé95;eËòãy°K7qvc9\Ï\”#\Îd','2026-11-05 08:14:17.264'),(117,'create_license_runtime_coordination',_binary '—Çn®™\Õ\·\Œ¡¡å\ÒG\Ûè\Î\–\Ë!Tæπªw˝\Z≤','2026-11-05 08:14:17.320'),(118,'runtime_component_lifecycle',_binary '\‚\√\ﬁõß˛\∆\Òa8\Õ\≈\cgyJ;qâ9^\ı\ˆ\‰\r\Ê\0&ü','2026-11-05 08:14:17.372'),(119,'license_installation_baseline',_binary 'NØ?ÆÇ¸◊ØW-ha∏ú\¬\⁄b\À\\0∆ö[\Â/˝/.','2026-11-05 08:14:17.384'),(120,'repair_managed_browser_refresh_ttl',_binary 'X?\‹7!¡`øÅ@\»\—4ÄV\≈\√\ÌªO\–Uò\ÿ[ãÖ\n','2026-11-05 08:14:17.386'),(121,'personnel_handover_orchestration',_binary '\ﬁu4ìg\“{\Õã\‰,Mp0I\»\√\ﬂCx∑\‡\ c2\€N\‹','2026-11-05 08:14:17.522'),(122,'subsystem_access_operations',_binary '^ÕÅ”πØ•\ÿ¸ói\Â}Ω_fÉxXî˛˚\Ú´èq˚º\√\Â\r','2026-11-05 08:14:17.566'),(123,'audit_ip_provenance',_binary '-ªQ∫\"|QÓî´ÆÍñë∏g2Ã†\ÿ&T dˇx\ˆ\rH','2026-11-05 08:14:17.628'),(124,'keycloak_event_cursor',_binary '!F\˜S™\0ê\Ç•\Õ\«Å;\Ú;61\¬\€\Ìßxù∏\ ','2026-11-05 08:14:17.642'),(125,'builtin_component_registration',_binary '\Ëd\ı+o/i\‚¬ê\ﬁ%wHIC«ä∏Åç7~S\≈^£|','2026-11-05 08:14:17.700'),(126,'personnel_approval_exception_outbox',_binary '˛ä\Èy\…øÇnV©\·zb\Ê∞Fe†âR\ÊU\Ô\«5ô\’¶','2026-11-05 08:14:17.721'),(127,'audit_login_ip_source',_binary '˛D<êçq\√Böoua†∏T#Ω∫¿w\Õ	É\"\€\·Y','2026-11-05 08:14:17.768'),(128,'create_credential_encryption_challenge',_binary '|\Ÿ¿µWoùcÀç`÷ú9âñ´\‰áπ!ÖâUã∫,\√\\','2026-11-05 08:14:17.784'),(129,'audit_payload_hash_alg',_binary '¿óE±=ÅP\¬P§~\≈J`nú\Œ\Ï\"-+æF\ÃT\œ\ÀØ','2026-11-05 08:14:17.828'),(130,'audit_event_append_only',_binary '¿\Û}làyÄ\ÌQ4pS;í}∞ºG\Ètùª+xÖ5JO','2026-11-05 08:14:17.839'),(131,'audit_event_hash_chain',_binary '|\‡Äb\Ó√∏Pé?ûø|]2\ZsLrrWJ\0≥lW0','2026-11-05 08:14:17.895'),(132,'subsystem_access_deployment_attempt',_binary 'v\…z[\◊\Í˝\ﬁ/M\«\·a\ÿ\–)\€(fﬁù¡i¨`\”\‡f=','2026-11-05 08:14:17.911'),(133,'audit_event_dedup_environment',_binary 'p´:¨\…}Ä√ç\ÊõNz\Ûª?n≈Ä™\û\Ã\ŒÀ∞wo','2026-11-05 08:14:17.974'),(134,'create_public_transport_session_cap',_binary '\ÃdJ_W\»\‚§@m™8?\\¨Æ\ÙN∑<¢Ω\È6\'','2026-11-05 08:14:17.990'),(135,'add_permission_grant_policy',_binary 'd©ò0=/ìwª∫\˜ !mß{ôöz¸^•\\\…Z˛\Zq%','2026-11-05 08:14:18.000'),(136,'retire_contract_management_bootstrap_application',_binary '\ƒ\ráE\€)E,0\’\…\Î \ÿpˇûè7\À\⁄p\Ò\Õ\‹Qòw','2026-11-05 08:14:18.006');
/*!40000 ALTER TABLE `platform_schema_migration` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `platform_setting`
--

DROP TABLE IF EXISTS `platform_setting`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `platform_setting` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `organization_name` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL,
  `organization_alias` varchar(64) COLLATE utf8mb4_unicode_ci NOT NULL,
  `timezone` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `qualification` varchar(500) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '',
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_platform_setting_tenant` (`tenant_id`),
  CONSTRAINT `fk_platform_setting_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `platform_setting`
--

LOCK TABLES `platform_setting` WRITE;
/*!40000 ALTER TABLE `platform_setting` DISABLE KEYS */;
/*!40000 ALTER TABLE `platform_setting` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `sec_login_attempt`
--

DROP TABLE IF EXISTS `sec_login_attempt`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `sec_login_attempt` (
  `id` bigint unsigned NOT NULL AUTO_INCREMENT,
  `occurred_at` datetime(3) NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `account_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `username_snapshot` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `ip_address` varbinary(16) DEFAULT NULL,
  `user_agent` varchar(1000) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `result` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `failure_reason` varchar(64) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `cleared_at` datetime(3) DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_sec_login_attempt_account_active` (`tenant_id`,`account_id`,`result`,`cleared_at`,`occurred_at`),
  KEY `idx_sec_login_attempt_tenant_occurred` (`tenant_id`,`occurred_at`),
  KEY `fk_sec_login_attempt_account` (`account_id`),
  CONSTRAINT `fk_sec_login_attempt_account` FOREIGN KEY (`account_id`) REFERENCES `iam_account` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_sec_login_attempt_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `sec_login_attempt`
--

LOCK TABLES `sec_login_attempt` WRITE;
/*!40000 ALTER TABLE `sec_login_attempt` DISABLE KEYS */;
/*!40000 ALTER TABLE `sec_login_attempt` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `sec_login_policy`
--

DROP TABLE IF EXISTS `sec_login_policy`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `sec_login_policy` (
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `max_failed_attempts` int unsigned NOT NULL,
  `lockout_duration_seconds` int unsigned NOT NULL,
  `failure_reset_window_seconds` int unsigned NOT NULL,
  `idle_timeout_seconds` int unsigned NOT NULL DEFAULT '1800',
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`tenant_id`),
  CONSTRAINT `fk_sec_login_policy_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `sec_login_policy`
--

LOCK TABLES `sec_login_policy` WRITE;
/*!40000 ALTER TABLE `sec_login_policy` DISABLE KEYS */;
/*!40000 ALTER TABLE `sec_login_policy` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `sec_mfa_step_up_grant`
--

DROP TABLE IF EXISTS `sec_mfa_step_up_grant`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `sec_mfa_step_up_grant` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `account_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `session_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `mfa_challenge_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `challenge_hash` binary(32) NOT NULL,
  `grant_hash` binary(32) DEFAULT NULL,
  `challenge_expires_at` datetime(3) NOT NULL,
  `grant_expires_at` datetime(3) DEFAULT NULL,
  `granted_at` datetime(3) DEFAULT NULL,
  `consumed_at` datetime(3) DEFAULT NULL,
  `status` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `created_at` datetime(3) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_mfa_step_up_challenge_hash` (`challenge_hash`),
  UNIQUE KEY `uk_mfa_step_up_grant_hash` (`grant_hash`),
  KEY `idx_mfa_step_up_session` (`tenant_id`,`account_id`,`session_id`,`status`,`grant_expires_at`),
  KEY `idx_mfa_step_up_challenge_expiry` (`status`,`challenge_expires_at`),
  KEY `fk_mfa_step_up_grant_account` (`account_id`),
  KEY `fk_mfa_step_up_grant_session` (`session_id`),
  KEY `fk_mfa_step_up_grant_challenge` (`mfa_challenge_id`),
  CONSTRAINT `fk_mfa_step_up_grant_account` FOREIGN KEY (`account_id`) REFERENCES `iam_account` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_mfa_step_up_grant_challenge` FOREIGN KEY (`mfa_challenge_id`) REFERENCES `iam_mfa_challenge` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_mfa_step_up_grant_session` FOREIGN KEY (`session_id`) REFERENCES `iam_session` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_mfa_step_up_grant_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `sec_mfa_step_up_grant`
--

LOCK TABLES `sec_mfa_step_up_grant` WRITE;
/*!40000 ALTER TABLE `sec_mfa_step_up_grant` DISABLE KEYS */;
/*!40000 ALTER TABLE `sec_mfa_step_up_grant` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `settings_access`
--

DROP TABLE IF EXISTS `settings_access`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `settings_access` (
  `id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `public_origin` varchar(255) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT '',
  `allow_insecure_http_redirect` tinyint(1) NOT NULL DEFAULT '0',
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `created_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `updated_at` datetime(3) NOT NULL,
  `updated_by` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_settings_access_tenant` (`tenant_id`),
  CONSTRAINT `fk_settings_access_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `settings_access`
--

LOCK TABLES `settings_access` WRITE;
/*!40000 ALTER TABLE `settings_access` DISABLE KEYS */;
/*!40000 ALTER TABLE `settings_access` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `subsystem_access_deployment_attempt`
--

DROP TABLE IF EXISTS `subsystem_access_deployment_attempt`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `subsystem_access_deployment_attempt` (
  `tenant_id` char(26) COLLATE utf8mb4_unicode_ci NOT NULL,
  `operation_id` char(26) COLLATE utf8mb4_unicode_ci NOT NULL,
  `application_id` char(26) COLLATE utf8mb4_unicode_ci NOT NULL,
  `environment_id` char(26) COLLATE utf8mb4_unicode_ci NOT NULL,
  `generation` bigint unsigned NOT NULL,
  `phase` varchar(16) COLLATE utf8mb4_unicode_ci NOT NULL,
  `initial_runtime_provisioning` tinyint(1) NOT NULL DEFAULT '0',
  `runtime_expectations` json DEFAULT NULL,
  `candidate_snapshot` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '',
  `manifest_checksum` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '',
  `created_at` datetime(3) NOT NULL,
  `updated_at` datetime(3) NOT NULL,
  PRIMARY KEY (`tenant_id`,`operation_id`),
  CONSTRAINT `chk_access_deployment_phase` CHECK ((`phase` in (_utf8mb4'PREPARED',_utf8mb4'DISPATCHED',_utf8mb4'SUCCEEDED',_utf8mb4'FAILED',_utf8mb4'RETRY_REQUESTED')))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `subsystem_access_deployment_attempt`
--

LOCK TABLES `subsystem_access_deployment_attempt` WRITE;
/*!40000 ALTER TABLE `subsystem_access_deployment_attempt` DISABLE KEYS */;
/*!40000 ALTER TABLE `subsystem_access_deployment_attempt` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `subsystem_access_operation`
--

DROP TABLE IF EXISTS `subsystem_access_operation`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `subsystem_access_operation` (
  `id` char(26) COLLATE utf8mb4_unicode_ci NOT NULL,
  `tenant_id` char(26) COLLATE utf8mb4_unicode_ci NOT NULL,
  `application_id` char(26) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `environment_id` char(26) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `application_code` varchar(64) COLLATE utf8mb4_unicode_ci NOT NULL,
  `environment_code` varchar(16) COLLATE utf8mb4_unicode_ci NOT NULL,
  `action` varchar(16) COLLATE utf8mb4_unicode_ci NOT NULL,
  `stage` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `status` varchar(16) COLLATE utf8mb4_unicode_ci NOT NULL,
  `preview_version` varchar(64) COLLATE utf8mb4_unicode_ci NOT NULL,
  `request_digest` char(64) COLLATE utf8mb4_unicode_ci NOT NULL,
  `public_origin` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '',
  `auth_provider` varchar(64) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '',
  `initial_admin_id` char(26) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `idempotency_key` varchar(160) COLLATE utf8mb4_unicode_ci NOT NULL,
  `operator_id` char(26) COLLATE utf8mb4_unicode_ci NOT NULL,
  `lease_owner` varchar(64) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `lease_expires_at` datetime(3) DEFAULT NULL,
  `attempt_count` int unsigned NOT NULL DEFAULT '0',
  `error_code` varchar(128) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `error_message` varchar(1000) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `result_ref` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `active_slot` varchar(160) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `updated_at` datetime(3) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_subsystem_access_operation_idempotency` (`tenant_id`,`idempotency_key`),
  UNIQUE KEY `uq_subsystem_access_operation_active` (`active_slot`),
  KEY `idx_subsystem_access_operation_target` (`tenant_id`,`application_code`,`environment_code`,`created_at`),
  KEY `idx_subsystem_access_operation_status` (`tenant_id`,`status`,`updated_at`),
  KEY `idx_subsystem_access_operation_lease` (`status`,`lease_expires_at`),
  CONSTRAINT `chk_subsystem_access_operation_action` CHECK ((`action` in (_utf8mb4'ONBOARD',_utf8mb4'ADOPT',_utf8mb4'RETRY',_utf8mb4'UPDATE'))),
  CONSTRAINT `chk_subsystem_access_operation_stage` CHECK ((`stage` in (_utf8mb4'CHECK',_utf8mb4'DIRECTORY',_utf8mb4'AUTH',_utf8mb4'DEPLOY',_utf8mb4'READINESS',_utf8mb4'RESULT'))),
  CONSTRAINT `chk_subsystem_access_operation_status` CHECK ((`status` in (_utf8mb4'PENDING',_utf8mb4'RUNNING',_utf8mb4'WAITING',_utf8mb4'FAILED',_utf8mb4'SUCCEEDED')))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `subsystem_access_operation`
--

LOCK TABLES `subsystem_access_operation` WRITE;
/*!40000 ALTER TABLE `subsystem_access_operation` DISABLE KEYS */;
/*!40000 ALTER TABLE `subsystem_access_operation` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `subsystem_access_operation_stage`
--

DROP TABLE IF EXISTS `subsystem_access_operation_stage`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `subsystem_access_operation_stage` (
  `id` char(26) COLLATE utf8mb4_unicode_ci NOT NULL,
  `tenant_id` char(26) COLLATE utf8mb4_unicode_ci NOT NULL,
  `operation_id` char(26) COLLATE utf8mb4_unicode_ci NOT NULL,
  `stage` varchar(32) COLLATE utf8mb4_unicode_ci NOT NULL,
  `status` varchar(16) COLLATE utf8mb4_unicode_ci NOT NULL,
  `attempt_count` int unsigned NOT NULL DEFAULT '0',
  `error_code` varchar(128) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `error_message` varchar(1000) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `evidence_ref` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `started_at` datetime(3) DEFAULT NULL,
  `finished_at` datetime(3) DEFAULT NULL,
  `version` bigint unsigned NOT NULL DEFAULT '1',
  `created_at` datetime(3) NOT NULL,
  `updated_at` datetime(3) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_subsystem_access_operation_stage` (`tenant_id`,`operation_id`,`stage`),
  KEY `idx_subsystem_access_stage_status` (`tenant_id`,`status`,`updated_at`),
  KEY `fk_subsystem_access_stage_operation` (`operation_id`),
  CONSTRAINT `fk_subsystem_access_stage_operation` FOREIGN KEY (`operation_id`) REFERENCES `subsystem_access_operation` (`id`) ON DELETE CASCADE,
  CONSTRAINT `chk_subsystem_access_stage_name` CHECK ((`stage` in (_utf8mb4'CHECK',_utf8mb4'DIRECTORY',_utf8mb4'AUTH',_utf8mb4'DEPLOY',_utf8mb4'READINESS',_utf8mb4'RESULT'))),
  CONSTRAINT `chk_subsystem_access_stage_status` CHECK ((`status` in (_utf8mb4'PENDING',_utf8mb4'RUNNING',_utf8mb4'WAITING',_utf8mb4'FAILED',_utf8mb4'SUCCEEDED')))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `subsystem_access_operation_stage`
--

LOCK TABLES `subsystem_access_operation_stage` WRITE;
/*!40000 ALTER TABLE `subsystem_access_operation_stage` DISABLE KEYS */;
/*!40000 ALTER TABLE `subsystem_access_operation_stage` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `subsystem_deployment_state`
--

DROP TABLE IF EXISTS `subsystem_deployment_state`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `subsystem_deployment_state` (
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `environment_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_code` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `environment_code` varchar(16) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `initial_admin_user_id` char(26) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `initial_access_assigned_at` datetime(3) DEFAULT NULL,
  `status` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `operation` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `generation` bigint unsigned NOT NULL DEFAULT '1',
  `attempt_count` int unsigned NOT NULL DEFAULT '0',
  `desired_manifest_checksum` varchar(80) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `applied_manifest_checksum` varchar(80) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `manifest_drift_status` varchar(16) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT 'UNKNOWN',
  `manifest_last_applied_at` datetime(3) DEFAULT NULL,
  `manifest_last_verified_at` datetime(3) DEFAULT NULL,
  `last_error_code` varchar(128) CHARACTER SET ascii COLLATE ascii_bin DEFAULT NULL,
  `last_error_message` varchar(1000) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `started_at` datetime(3) DEFAULT NULL,
  `completed_at` datetime(3) DEFAULT NULL,
  `created_at` datetime(3) NOT NULL,
  `updated_at` datetime(3) NOT NULL,
  PRIMARY KEY (`tenant_id`,`environment_id`),
  UNIQUE KEY `uk_subsystem_deployment_environment` (`tenant_id`,`application_id`,`environment_id`),
  KEY `idx_subsystem_deployment_status` (`tenant_id`,`status`,`updated_at`),
  KEY `fk_subsystem_deployment_application` (`application_id`),
  KEY `fk_subsystem_deployment_environment` (`environment_id`),
  KEY `idx_subsystem_deployment_initial_admin` (`tenant_id`,`initial_admin_user_id`),
  KEY `idx_subsystem_manifest_drift` (`tenant_id`,`manifest_drift_status`,`updated_at`),
  CONSTRAINT `fk_subsystem_deployment_application` FOREIGN KEY (`application_id`) REFERENCES `platform_application` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_subsystem_deployment_environment` FOREIGN KEY (`environment_id`) REFERENCES `platform_application_environment` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_subsystem_deployment_initial_admin` FOREIGN KEY (`tenant_id`, `initial_admin_user_id`) REFERENCES `iam_user` (`tenant_id`, `id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_subsystem_deployment_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `subsystem_deployment_state`
--

LOCK TABLES `subsystem_deployment_state` WRITE;
/*!40000 ALTER TABLE `subsystem_deployment_state` DISABLE KEYS */;
INSERT INTO `subsystem_deployment_state` VALUES ('01J00000000000000000000000','01J00000000000000000000001','01J00000000000000000000002','platform','dev',NULL,'2026-11-05 08:14:15.013','READY','MIGRATION_BACKFILL',1,0,NULL,NULL,'UNKNOWN',NULL,NULL,NULL,NULL,NULL,NULL,'2026-11-05 08:14:15.013','2026-11-05 08:14:15.013'),('01J00000000000000000000000','01M6NCECDZ74Q9CRCTG5KG2Y9Q','01M6NCECDZ1ZXF46Z3VFDWAAVD','contract_management','dev','01M6NCCF26PJBZBZW1T4V0XAFQ',NULL,'PROVISIONING','ONBOARD',1,1,NULL,NULL,'UNKNOWN',NULL,NULL,NULL,NULL,'2026-11-05 08:15:43.552',NULL,'2026-11-05 08:15:43.552','2026-11-05 08:15:43.552');
/*!40000 ALTER TABLE `subsystem_deployment_state` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `subsystem_service_instance`
--

DROP TABLE IF EXISTS `subsystem_service_instance`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `subsystem_service_instance` (
  `tenant_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `environment_id` char(26) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `application_code` varchar(64) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `environment_code` varchar(16) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `service_name` varchar(128) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `service_role` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL,
  `protocol` varchar(16) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT 'http',
  `internal_host` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `internal_port` int unsigned NOT NULL,
  `path_prefix` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '',
  `health_endpoint` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '',
  `version` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '',
  `status` varchar(32) CHARACTER SET ascii COLLATE ascii_bin NOT NULL DEFAULT 'DISCOVERED',
  `last_seen_at` datetime(3) DEFAULT NULL,
  `created_at` datetime(3) NOT NULL,
  `updated_at` datetime(3) NOT NULL,
  PRIMARY KEY (`tenant_id`,`environment_id`,`service_name`,`service_role`),
  KEY `idx_subsystem_service_health` (`tenant_id`,`application_code`,`environment_code`,`status`,`last_seen_at`),
  KEY `fk_subsystem_service_application` (`application_id`),
  KEY `fk_subsystem_service_environment` (`environment_id`),
  CONSTRAINT `fk_subsystem_service_application` FOREIGN KEY (`application_id`) REFERENCES `platform_application` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fk_subsystem_service_environment` FOREIGN KEY (`environment_id`) REFERENCES `platform_application_environment` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fk_subsystem_service_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `iam_tenant` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `subsystem_service_instance`
--

LOCK TABLES `subsystem_service_instance` WRITE;
/*!40000 ALTER TABLE `subsystem_service_instance` DISABLE KEYS */;
/*!40000 ALTER TABLE `subsystem_service_instance` ENABLE KEYS */;
UNLOCK TABLES;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-11-05 16:22:24
