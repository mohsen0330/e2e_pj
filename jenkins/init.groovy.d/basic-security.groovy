import jenkins.model.*
import hudson.security.*

def env = System.getenv()
def instance = Jenkins.getInstance()

def user = env['JENKINS_ADMIN_USER'] ?: 'admin'
def pass = env['JENKINS_ADMIN_PASS'] ?: 'admin123!'

def hudsonRealm = new HudsonPrivateSecurityRealm(false)
if (hudsonRealm.getUser(user) == null) {
  def u = hudsonRealm.createAccount(user, pass)
  u.save()
  println "Created user: ${user}"
}
instance.setSecurityRealm(hudsonRealm)
instance.setAuthorizationStrategy(new FullControlOnceLoggedInAuthorizationStrategy())
instance.save()
