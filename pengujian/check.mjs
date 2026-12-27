import { PHP } from '@php-wasm/universal';
import { loadNodeRuntime } from '@php-wasm/node';
import fs from 'node:fs';
const php=new PHP(await loadNodeRuntime('8.3',{emscriptenOptions:{processId:123}}));
for (let file of fs.readdirSync('../api',{recursive:true}).filter(f=>f.endsWith('.php'))){
let data=fs.readFileSync('../api/'+file,'utf8');
php.writeFile('/tmp/'+file.split('/').pop(),data);
let result=await php.run({code:'<?php token_get_all(file_get_contents("/tmp/'+file.split('/').pop()+'"),TOKEN_PARSE); echo "ok";'});
if(result.text!=='ok') throw Error(file+result.text);
}
console.log('PHP parse passed', (await php.run({code:'<?php print_r(PDO::getAvailableDrivers());echo extension_loaded("mbstring");'})).text);
let setup=`<?php
require '/tmp/response.php';
require '/tmp/AuthMiddleware.php';
require '/tmp/MasterController.php';
require '/tmp/TicketRepository.php';
$db=new PDO('sqlite:/tmp/demo.db');
$db->setAttribute(PDO::ATTR_DEFAULT_FETCH_MODE,PDO::FETCH_ASSOC);
$user=['id'=>1,'role_code'=>'admin','name'=>'Test'];`;
await php.run({code:setup+`
$db->exec("CREATE TABLE roles(id INTEGER PRIMARY KEY,code TEXT); INSERT INTO roles VALUES(2,'karyawan');
CREATE TABLE departments(id INTEGER PRIMARY KEY,name TEXT,code TEXT); INSERT INTO departments VALUES(1,'IT','IT');
CREATE TABLE users(id INTEGER PRIMARY KEY,role_id,department_id,employee_id,name,email UNIQUE,password_hash);
CREATE TABLE devices(id INTEGER PRIMARY KEY,category_id,name,asset_code UNIQUE,location,asset_photo);
CREATE TABLE ticket_categories(id INTEGER PRIMARY KEY,name,slug);
CREATE TABLE tickets(id INTEGER PRIMARY KEY,category_id,device_id,status,assignment_state,reporter_id,ticket_number);
CREATE TABLE ticket_resolutions(ticket_id INTEGER);
CREATE TABLE ticket_histories(ticket_id,actor_id,actor_name,title,description,note_type,attachment_path,attachment_name,attachment_size);
CREATE TABLE notifications(user_id,role_code,title,body,type,ticket_id,transfer_id,is_read);
INSERT INTO tickets VALUES(1,9,8,'Diproses','completed',2,'T1'),(2,9,8,'Menunggu','unassigned',2,'T2');
INSERT INTO ticket_resolutions VALUES(1);");`});
php.writeFile('/tmp/MasterController.php',php.readFileAsText('/tmp/MasterController.php').replaceAll(' FOR UPDATE',''));
let n=0;
async function test(label,code,data,status){
let r=await php.run({code:setup+"\n$_POST=json_decode('"+JSON.stringify(data)+"',true);"+code});
if(r.httpStatusCode!==status||!r.text.startsWith('{'))throw Error(label+' '+r.httpStatusCode+' '+r.text.slice(0,350)+r.errors);
console.log(++n,label,status);return JSON.parse(r.text).data;
}
let b={name:'Akun uji',department_id:1,email:'test@example.org',password:'test-only-123',confirmation:'test-only-123'};
for(let [name,body,s]of [['no admin',{...b,role:'admin'},403],['password mismatch',{...b,confirmation:'no'},422],['wrong department',{...b,department_id:8},422],['register',b,201],['duplicate',b,409]])await test(name,'MasterController::register($db);',body,s);
await test('employee permission',"AuthMiddleware::requireRole(['role_code'=>'karyawan'],['admin']);",{},403);
let row={name:'Aset',category_id:1,asset_code:'AA'};
for(let [k,id,body,status]of [['categories',0,{name:'Printer'},200],['categories',1,{name:'Printer2'},200],['categories',0,{name:'Printer2'},409],['devices',0,row,200],['devices',1,{...row,name:'Epson'},200],['categories',1,{action:'delete'},409],['',0,{},200],['devices',1,{action:'delete'},200],['categories',1,{action:'delete'},200]]){
const data=await test(k+' '+id,`MasterController::manage($db,[],'${k?'POST':'GET'}','${k}',${id});`,body,status);
if(!k&&data.devices[0].name!=='Epson')throw Error('edit');
}
for(let [role,id,s]of [['teknisi',1,403],['admin',2,409],['admin',1,200],['admin',1,409]])await test('approve '+role+' '+id,`$user['role_code']='${role}';MasterController::approve($db,$user,${id});`,{},s);
process.exit(0);
