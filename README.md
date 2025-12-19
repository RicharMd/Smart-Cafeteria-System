# Smart Cafeteria System: A Comprehensive Full-Stack Solution

## Overview
The **Smart Cafeteria System** is a research-oriented full-stack application that integrates advanced database management, high-concurrency transaction handling, and Artificial Intelligence to revolutionize cafeteria operations. This project demonstrates a complete data lifecycle from OLTP (Online Transaction Processing) to OLAP (Online Analytical Processing), enhanced by a Large Language Model (LLM) for intelligent user interaction.

## 1. System Architecture

The system follows a modern data engineering pipeline, ensuring data consistency, scalability, and intelligent accessibility.

```mermaid
graph TD
    subgraph Data_Layer
        OLTP[(MySQL OLTP DB)] -->|ETL Process| DW[(Data Warehouse)]
        OLTP -->|Real-time Sync| Backend
    end

    subgraph Backend_Layer
        Backend[Python Flask Server]
        Sim[Transaction Simulator] -->|Concurrent Orders| OLTP
    end

    subgraph AI_Layer
        Backend -->|Schema & Prompt| GPT4[GPT-4 API]
        GPT4 -->|SQL / Natural Language| Backend
    end

    subgraph Frontend_Layer
        Client[Web Client] -->|HTTP Request| Backend
        Backend -->|JSON Response| Client
    end

    classDef db fill:#e1f5fe,stroke:#01579b,stroke-width:2px;
    classDef ai fill:#f3e5f5,stroke:#4a148c,stroke-width:2px;
    class OLTP,DW db;
    class GPT4 ai;
```

## 2. Database Design

This project emphasizes rigorous database design principles to ensure data integrity and analytical capability.

### Normalization (OLTP)
The operational database is designed to meet **Boyce-Codd Normal Form (BCNF)** and **Fourth Normal Form (4NF)** standards.
- **Goal:** Minimize redundancy and prevent update anomalies.
- **Implementation:** Decomposed complex relations (e.g., `Staff`, `Menu`, `Orders`) into atomic tables to handle multi-valued dependencies efficiently.

### OLAP Analysis & Data Warehouse
To support business intelligence, we transformed operational data into a **Star Schema** for the Data Warehouse.
- **Fact Table:** `Fact_Sales` (Centralized metrics like revenue, quantity).
- **Dimension Tables:** `Dim_Time`, `Dim_Location`, `Dim_Product`.
- **Analytics:** Enables complex aggregations (CUBE, ROLLUP) for trend analysis and financial reporting.

## 3. AI Integration

The system integrates **GPT-4** to bridge the gap between non-technical users and complex database queries.

### Text-to-SQL Engine
- **Mechanism:** The backend dynamically injects the database schema (Pure ASCII format) into the LLM context.
- **Workflow:**
    1.  User asks a natural language question (e.g., "What is the top-selling dish in Zone A?").
    2.  GPT-4 generates a syntactically correct SQL query based on the schema.
    3.  System executes the query against the MySQL database.

### Intelligent Q&A
- **Mode A (SQL Generation):** Returns the raw SQL for validation/debugging.
- **Mode B (Natural Language Response):** The query results are fed back into the LLM to generate a human-friendly response, incorporating "British dry humor" and personalized recommendations as per the prompt engineering design.

## 4. Technical Highlights

### High-Concurrency Transaction Handling
The system includes a robust simulation module (`OLTP_PY_SIMULATING_WEEK.py`) to stress-test the database.
- **Concurrency Control:** Utilizes Python `threading` to simulate hundreds of concurrent orders.
- **ACID Compliance:** Implements `READ COMMITTED` isolation levels and explicit Transaction Control Language (TCL) (`COMMIT`, `ROLLBACK`) to ensure data consistency under load.
- **Locking Mechanisms:** Thread-level locks (`threading.Lock`) prevent race conditions during local state updates.

### Automated Simulation
- **Capacity:** Capable of generating thousands of transactions per simulation cycle.
- **Monitoring:** Real-time progress tracking with `tqdm` and detailed logging of successful/failed transactions.

## Getting Started

### Prerequisites
- Python 3.8+
- MySQL Server 8.0+
- OpenAI API Key

### Installation
1. Clone the repository.
2. Install dependencies:
   ```bash
   pip install -r LLM/backend/requirements.txt
   ```
3. Initialize the database using scripts in `OLTP_SCRIPT/`.

### Running the System
- **Start Backend:**
  ```bash
  python LLM/backend/server.py
  ```
- **Run Simulation:**
  ```bash
  python OLTP_SCRIPT/OLTP_PY_SIMULATING_WEEK.py
  ```

