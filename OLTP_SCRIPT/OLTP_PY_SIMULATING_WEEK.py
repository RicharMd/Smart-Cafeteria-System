import mysql.connector
import threading
from datetime import datetime
import time
from tqdm import tqdm  



DB_CONFIG = {
    'host': 'your_ip',
    'user': 'remote_user',
    'password': 'your_password',
    'database': 'cafeteria',
    'autocommit': False
}

total_orders = 200
completed_orders = 0
failed_orders = 0
lock = threading.Lock()

def generate_order(pbar):
    global completed_orders, failed_orders
    try:
        conn = mysql.connector.connect(**DB_CONFIG)
        cursor = conn.cursor()
        cursor.execute("SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED")
        
        # Call stored procedure
        cursor.callproc("GenerateCompleteTransaction")
        conn.commit()
        
        # Update progress
        with lock:
            completed_orders += 1
            pbar.update(1)
            
        # Print success message with timestamp
        print(f"\n[SUCCESS] {datetime.now().strftime('%H:%M:%S')} Order submitted successfully")
        
    except mysql.connector.Error as err:
        with lock:
            failed_orders += 1
        print(f"\n[ERROR] {datetime.now().strftime('%H:%M:%S')} Error: {err}")
        conn.rollback()
    finally:
        if 'conn' in locals() and conn.is_connected():
            cursor.close()
            conn.close()

def simulate_week_orders():
    start_time = time.time()
    conn = mysql.connector.connect(**DB_CONFIG)
    cursor = conn.cursor()    
    cursor.callproc("clear_data")

    # Initialize progress bar
    with tqdm(total=total_orders, desc="Simulation Progress", unit="order", 
             bar_format="{l_bar}{bar}| {n_fmt}/{total_fmt} [Remaining: {remaining}]") as pbar:
        
        threads = []
        for _ in range(total_orders):
            t = threading.Thread(target=generate_order, args=(pbar,))
            threads.append(t)
            t.start()
            time.sleep(0.1) 
            
        for t in threads:
            t.join()

    duration = time.time() - start_time
    print(f"\n{'='*40}")
    print(f"Simulation completed! Duration: {duration:.2f}s")
    print(f"Successful Orders: {completed_orders} | Failed Orders: {failed_orders}")
    print(f"Throughput: {completed_orders/duration:.2f} orders/sec")
    print(f"{'='*40}")

if __name__ == "__main__":
    print("\nStarting Weekly Cafeteria Order Simulation (Generating 200 concurrent orders)...")
    print(f"Start Time: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
    
    simulate_week_orders()
    
    print("\nValidation Suggestions:")
    print("1. Execute the following SQL to check daily order distribution:")
    print("   SELECT DATE(order_time) AS day, COUNT(*) FROM `Order` GROUP BY day;")
    print("2. Check financial record integrity:")
    print("   SELECT record_date, SUM(income), SUM(expenditure) FROM Finance GROUP BY record_date;")