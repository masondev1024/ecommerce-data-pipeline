# AI E-commerce Data Pipeline

A commercial-grade ETL pipeline that merges historical e-commerce data with real-time web scraping and LLM-based sentiment analysis.

## Key Features
* **Hybrid Extraction**: Combines large static datasets (Kaggle) with real-time scraping (Selenium).
* **AI Transformation**: Uses **Claude 3.5** to turn raw customer reviews into structured sentiment data.
* **Cost-Optimized Cloud**: AWS architecture designed to minimize costs (No NAT Gateway, SSM-based access).
* **Production Ready**: Built with Docker, automated QA, and FastAPI for data serving.

## Tech Stack
* **Language**: Python (FastAPI, Pandas)
* **Cloud**: AWS (EC2, RDS, S3, Lambda)
* **Database**: PostgreSQL
* **DevOps**: Docker, Terraform, GitHub Actions

## Project Structure
* `/src`: ETL logic and API server code.
* `/sql`: Database schema and optimization scripts.
* `/docs`: Architecture diagrams and design notes.

## Roadmap
1.  **Phase 1**: Docker & Scraping environment setup. **(Current)**
2.  **Phase 2**: AWS Infrastructure (VPC/RDS) via Terraform.
3.  **Phase 3**: LLM (Claude) integration & Data cleansing.
4.  **Phase 4**: Dashboard & Automated Reporting.
