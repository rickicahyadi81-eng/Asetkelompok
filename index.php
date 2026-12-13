<?php

/*
| Front controller untuk hosting yang document root-nya folder proyek ini
| (bukan folder public/). Bersama .htaccess di folder yang sama, aplikasi
| dapat dibuka langsung di https://domain-anda/ tanpa akhiran /public.
*/

require __DIR__.'/public/index.php';
