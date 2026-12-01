function requireAuth(req,res,next){ if(!req.session.user) return res.redirect('/login'); next(); }
function requireHR(req,res,next){ if(!req.session.user) return res.redirect('/login'); if(req.session.user.role!=='HR_ADMIN') return res.status(403).render('error',{message:'Access denied. HR/Admin permission required.'}); next(); }
module.exports={requireAuth,requireHR};
