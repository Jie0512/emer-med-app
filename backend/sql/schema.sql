-- MySQL dump 10.13  Distrib 8.0.46, for Win64 (x86_64)
--
-- Host: localhost    Database: emergency_db
-- ------------------------------------------------------
-- Server version	8.0.46

-- 目前基礎結構已包含既有資料庫升級 V1 至 V4 的最終結果：
-- V1：log_i 包含 levophed/dopamin/fentanyl/dormicum；
-- V2：emergency_logs.patient_id 使用 ON DELETE RESTRICT；
-- V3：patient.name 可為 NULL，且 barcode 有唯一索引；
-- V4：patient.barcode 可為 NULL。
-- 新建 emergency_db 時請執行此檔案；此檔案會先刪除同名資料表，
-- 因此只適用於新的測試資料庫，不要對含重要資料的資料庫執行。
-- 已有資料庫請不要執行此檔案，應先備份並依 database/migrations/ 執行升級。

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
-- Table structure for table `button_style`
--

DROP TABLE IF EXISTS `button_style`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `button_style` (
  `id` int NOT NULL AUTO_INCREMENT,
  `category` int DEFAULT NULL,
  `label` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `bg_color` int DEFAULT NULL,
  `text_color` int DEFAULT NULL,
  `need_timer` int DEFAULT NULL,
  `timer_sec` int DEFAULT NULL,
  `drug_name` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `unit` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `log_template` text COLLATE utf8mb4_unicode_ci,
  `priority` int DEFAULT NULL,
  `requires_time` int DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `button_style`
--

LOCK TABLES `button_style` WRITE;
/*!40000 ALTER TABLE `button_style` DISABLE KEYS */;
/*!40000 ALTER TABLE `button_style` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `emergency_logs`
--

DROP TABLE IF EXISTS `emergency_logs`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `emergency_logs` (
  `id` int NOT NULL AUTO_INCREMENT,
  `patient_id` int NOT NULL,
  `nurse_id` int DEFAULT NULL,
  `start_time` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `end_time` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `outcome` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `isStop` int DEFAULT '0',
  `residentCall` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `residentCallTime` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `chiefCall` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `chiefCallTime` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `attendingCall` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `attendingCallTime` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `anesthesiologistCall` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `anesthesiologistCallTime` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `emergencyTeamCall` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `emergencyTeamCallTime` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `otherCall` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `otherCallTime` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `residentArrive` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `residentArriveTime` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `chiefArrive` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `chiefArriveTime` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `attendingArrive` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `attendingArriveTime` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `anesthesiologistArrive` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `anesthesiologistArriveTime` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `emergencyTeamArrive` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `emergencyTeamArriveTime` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `otherArrive` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `otherArriveTime` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `patient_id` (`patient_id`),
  KEY `nurse_id` (`nurse_id`),
  CONSTRAINT `emergency_logs_ibfk_1` FOREIGN KEY (`patient_id`) REFERENCES `patient` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `emergency_logs_ibfk_2` FOREIGN KEY (`nurse_id`) REFERENCES `nurse` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `emergency_logs`
--

LOCK TABLES `emergency_logs` WRITE;
/*!40000 ALTER TABLE `emergency_logs` DISABLE KEYS */;
/*!40000 ALTER TABLE `emergency_logs` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `log_e`
--

DROP TABLE IF EXISTS `log_e`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `log_e` (
  `emergency_log_id` int NOT NULL,
  `has_pulse` int DEFAULT NULL,
  `breathe` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `SPO2` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `heart_rate` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `heartbeat` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `blood_pressure` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `destination` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  PRIMARY KEY (`emergency_log_id`),
  CONSTRAINT `log_e_ibfk_1` FOREIGN KEY (`emergency_log_id`) REFERENCES `emergency_logs` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `log_e`
--

LOCK TABLES `log_e` WRITE;
/*!40000 ALTER TABLE `log_e` DISABLE KEYS */;
/*!40000 ALTER TABLE `log_e` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `log_i`
--

DROP TABLE IF EXISTS `log_i`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `log_i` (
  `id` int NOT NULL AUTO_INCREMENT,
  `emergency_log_id` int NOT NULL,
  `button_style_id` int DEFAULT NULL,
  `timestamp` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `dosage` double DEFAULT NULL,
  `levophed` double DEFAULT NULL,
  `dopamin` double DEFAULT NULL,
  `fentanyl` double DEFAULT NULL,
  `dormicum` double DEFAULT NULL,
  `log_template` text COLLATE utf8mb4_unicode_ci,
  PRIMARY KEY (`id`),
  KEY `emergency_log_id` (`emergency_log_id`),
  KEY `button_style_id` (`button_style_id`),
  CONSTRAINT `log_i_ibfk_1` FOREIGN KEY (`emergency_log_id`) REFERENCES `emergency_logs` (`id`) ON DELETE CASCADE,
  CONSTRAINT `log_i_ibfk_2` FOREIGN KEY (`button_style_id`) REFERENCES `button_style` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `log_i`
--

LOCK TABLES `log_i` WRITE;
/*!40000 ALTER TABLE `log_i` DISABLE KEYS */;
/*!40000 ALTER TABLE `log_i` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `log_o`
--

DROP TABLE IF EXISTS `log_o`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `log_o` (
  `emergency_log_id` int NOT NULL,
  `gcs` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `pupil_size` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `breathe` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `SPO2` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `heartbeat` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `blood_pressure` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `has_pulse` int DEFAULT NULL,
  `heart_rate` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  PRIMARY KEY (`emergency_log_id`),
  CONSTRAINT `log_o_ibfk_1` FOREIGN KEY (`emergency_log_id`) REFERENCES `emergency_logs` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `log_o`
--

LOCK TABLES `log_o` WRITE;
/*!40000 ALTER TABLE `log_o` DISABLE KEYS */;
/*!40000 ALTER TABLE `log_o` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `nurse`
--

DROP TABLE IF EXISTS `nurse`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `nurse` (
  `id` int NOT NULL AUTO_INCREMENT,
  `name` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `barcode` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `barcode` (`barcode`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `nurse`
--

LOCK TABLES `nurse` WRITE;
/*!40000 ALTER TABLE `nurse` DISABLE KEYS */;
/*!40000 ALTER TABLE `nurse` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `patient`
--

DROP TABLE IF EXISTS `patient`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `patient` (
  `id` int NOT NULL AUTO_INCREMENT,
  `name` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `barcode` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_patient_barcode` (`barcode`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `patient`
--

LOCK TABLES `patient` WRITE;
/*!40000 ALTER TABLE `patient` DISABLE KEYS */;
/*!40000 ALTER TABLE `patient` ENABLE KEYS */;
UNLOCK TABLES;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-11-11 16:22:32
