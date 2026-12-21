require('dotenv').config();
const express=require('express'), mysql=require('mysql2/promise');
const app=express(); app.use(require('cors')()); app.use(express.json());
const db=mysql.createPool({host:process.env.DB_HOST||'localhost',user:process.env.DB_USER||'root',password:process.env.DB_PASSWORD||'',database:process.env.DB_NAME||'brewflow'});
const wrap=f=>(req,res,next)=>Promise.resolve(f(req,res)).catch(next);
const specs={categories:['name'],products:['category_id','name','price','description'],orders:['product_id','quantity','status']};
async function values(table,b){
 if(table==='categories'||table==='products'){if(typeof b.name!=='string'||!b.name.trim()) throw Error('Name required');}
 if(table==='products'&&(!Number.isInteger(Number(b.category_id))||Number(b.category_id)<1||!Number.isFinite(Number(b.price))||Number(b.price)<=0)) throw Error('Invalid category or price');
 if(table==='orders'){const q=Number(b.quantity); if(!Number.isInteger(q)||q<1||q>1000)throw Error('Invalid quantity'); const [p]=await db.execute('SELECT price FROM products WHERE id=?',[b.product_id]);if(!p.length)throw Error('Product not found'); const status=b.status||'Pending';if(!['Pending','Preparing','Completed'].includes(status))throw Error('Invalid status');return {product_id:b.product_id,quantity:q,status,unit_price:p[0].price,total_price:(q*Number(p[0].price)).toFixed(2)};}
 return Object.fromEntries(specs[table].map(k=>[k,b[k]??null]));
}
for(const table of Object.keys(specs)){
 const base='/api/'+table;
 app.get(base,wrap(async(req,res)=>{const sql=table==='orders'?'SELECT orders.*, products.name AS product_name FROM orders JOIN products ON products.id=orders.product_id ORDER BY orders.id DESC':`SELECT * FROM ${table} ORDER BY id DESC`;res.json((await db.query(sql))[0]);}));
 app.get(base+'/:id',wrap(async(req,res)=>{const [r]=await db.execute(`SELECT * FROM ${table} WHERE id=?`,[req.params.id]);res.status(r.length?200:404).json(r[0]||{error:'Not found'});}));
 app.post(base,wrap(async(req,res)=>{const v=await values(table,req.body);const keys=Object.keys(v);const [r]=await db.execute(`INSERT INTO ${table} (${keys.join(',')}) VALUES (${keys.map(()=>'?').join(',')})`,Object.values(v));res.status(201).json({id:r.insertId});}));
 app.put(base+'/:id',wrap(async(req,res)=>{let v;if(table==='orders'){const status=req.body.status;if(!['Pending','Preparing','Completed'].includes(status))throw Error('Invalid status');v={status};}else v=await values(table,req.body);const [r]=await db.execute(`UPDATE ${table} SET ${Object.keys(v).map(k=>k+'=?').join(',')} WHERE id=?`,[...Object.values(v),req.params.id]);res.status(r.affectedRows?200:404).json({updated:!!r.affectedRows});}));
 app.delete(base+'/:id',wrap(async(req,res)=>{const [r]=await db.execute(`DELETE FROM ${table} WHERE id=?`,[req.params.id]);res.status(r.affectedRows?200:404).json({deleted:!!r.affectedRows});}));
}
app.get('/api/dashboard',wrap(async(req,res)=>{const [[r]]=await db.query("SELECT (SELECT COUNT(*) FROM products) AS products, COUNT(*) AS orders, COALESCE(SUM(CASE WHEN status='Completed' THEN total_price ELSE 0 END),0) AS revenue FROM orders WHERE DATE(created_at)=CURDATE()");res.json(r);}));
app.use((e,req,res,next)=>res.status(e.code==='ER_ROW_IS_REFERENCED_2'?409:400).json({error:e.code==='ER_ROW_IS_REFERENCED_2'?'Delete dependent records first':e.message}));
app.listen(process.env.PORT||3000,'127.0.0.1',()=>console.log('BrewFlow API ready'));
